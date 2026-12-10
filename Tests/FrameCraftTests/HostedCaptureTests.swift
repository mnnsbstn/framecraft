import AppKit
import AVFoundation
import ScreenCaptureKit
import XCTest
@testable import FrameCraft

/// Explicitly opt-in: never records the developer's desktop during ordinary swift test.
@MainActor
final class HostedCaptureTests: XCTestCase {
    @MainActor
    final class Host {
        let root: URL
        let process = Process()
        var revision = 0
        var control: URL { root.appendingPathComponent("control.json") }
        init() throws {
            guard ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true",
                  ProcessInfo.processInfo.environment["FRAMECRAFT_HOSTED_CAPTURE"] == "1" else {
                throw XCTSkip("Live capture is restricted to the dedicated GitHub-hosted job.")
            }
            guard CGPreflightScreenCaptureAccess() else {
                throw NSError(domain: "HostedCapture", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "The hosted runner has no screen capture permission."])
            }
            _ = NSApplication.shared
            root = FileManager.default.temporaryDirectory.appendingPathComponent("FrameCraftHosted-\(UUID())")
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            let executable = try XCTUnwrap(ProcessInfo.processInfo.environment["FRAMECRAFT_CAPTURE_TARGET"])
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = [control.path]
            try process.run()
        }
        func close() {
            if process.isRunning { process.terminate() }
            try? FileManager.default.removeItem(at: root)
        }
        func command(x: Int = 100, y: Int = 100, cover: Bool = false) async throws {
            revision += 1
            let data = try JSONSerialization.data(withJSONObject: ["revision": revision, "x": x, "y": y, "cover": cover ? 1 : 0])
            try data.write(to: control, options: .atomic)
            for _ in 0..<100 {
                if let reply = try? Data(contentsOf: control.appendingPathExtension("status")),
                   let dictionary = try? JSONSerialization.jsonObject(with: reply) as? [String: Int],
                   dictionary["revision"] == revision {
                    try await Task.sleep(nanoseconds: 300_000_000)
                    return
                }
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            throw NSError(domain: "HostedCapture", code: 2,
                          userInfo: [NSLocalizedDescriptionKey: "The separate test window did not appear."])
        }
    }

    private func service(_ kind: CaptureSource.Kind) async throws -> CaptureService {
        let service = CaptureService()
        service.captureSystemAudio = false
        await service.refreshSources()
        let source = try XCTUnwrap(service.sources.first {
            $0.kind == kind && (kind != .window || $0.window?.title == "FrameCraft Hosted Capture Target")
        }, service.errorMessage ?? "Test capture source missing")
        service.selectedID = source.id
        return service
    }

    private func frame(_ url: URL, at time: Double) async throws -> CGImage {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = CMTime(value: 1, timescale: 10)
        generator.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 10)
        return try await generator.image(at: CMTime(seconds: time, preferredTimescale: 600)).image
    }

    private func assertColor(_ image: CGImage, channel: Int, x: Double = 0.5, y: Double = 0.5,
                             file: StaticString = #filePath, line: UInt = #line) {
        let pixel = AcceptanceFixture.pixel(image, x: x, y: y)
        XCTAssertGreaterThan(pixel[channel], 180, "\(pixel)", file: file, line: line)
        for other in 0..<3 where other != channel {
            XCTAssertLessThan(pixel[other], 80, "\(pixel)", file: file, line: line)
        }
    }

    func testWindowRecordingSurvivesMovementAndCoverThenSavesAndExports() async throws {
        let host = try Host(); defer { host.close() }
        try await host.command()
        let capture = try await service(.window)
        let url = host.root.appendingPathComponent("window.mp4")
        var finished: URL?
        capture.onFinished = { url, _, _, _ in finished = url }
        await capture.start(to: url)
        XCTAssertTrue(capture.isRecording, capture.errorMessage ?? "")
        guard capture.isRecording else { return }
        try await Task.sleep(nanoseconds: 1_000_000_000)
        try await host.command(x: 460, y: 300)
        try await Task.sleep(nanoseconds: 1_000_000_000)
        try await host.command(x: 460, y: 300, cover: true)
        try await Task.sleep(nanoseconds: 1_000_000_000)
        await capture.stop()
        XCTAssertNil(capture.errorMessage)
        XCTAssertEqual(finished, url)
        let asset = AVURLAsset(url: url)
        let duration = try await asset.load(.duration).seconds
        XCTAssertGreaterThan(duration, 3)
        for time in [0.5, 1.8, duration - 0.4] {
            let image = try await frame(url, at: time)
            XCTAssertEqual(image.width, 400); XCTAssertEqual(image.height, 300)
            assertColor(image, channel: 2)
        }
        let project = Project(duration: duration, trimEnd: duration, padding: 0, cornerRadius: 0)
        let package = host.root.appendingPathComponent("Captured.framecraft")
        _ = try await ProjectPersistence.shared.save(project: project, source: url, folder: package)
        let studio = StudioStore()
        try await studio.openProject(at: package)
        XCTAssertEqual(studio.project.duration, duration, accuracy: 0.05)
        let output = host.root.appendingPathComponent("export.mp4")
        let exporter = ExportService()
        let success = await exporter.export(source: try XCTUnwrap(studio.sourceURL), project: studio.project,
                                             destination: output, settings: ExportSettings(resolution: .hd))
        XCTAssertTrue(success, exporter.errorMessage ?? "")
        if success { assertColor(try await frame(output, at: 1), channel: 2) }
    }

    func testDisplayCaptureExcludesTheRecordingApplicationsWindow() async throws {
        let host = try Host(); defer { host.close() }
        try await host.command()
        let height = try XCTUnwrap(NSScreen.screens.first).frame.height
        let own = NSWindow(contentRect: NSRect(x: 200, y: height - 300, width: 160, height: 100),
                           styleMask: [.borderless], backing: .buffered, defer: false)
        own.isReleasedWhenClosed = false; own.backgroundColor = .red; own.hasShadow = false
        own.title = "FrameCraft Hosted Studio Stand-in"
        own.orderFrontRegardless()
        defer { own.orderOut(nil); own.close() }
        try await Task.sleep(nanoseconds: 300_000_000)
        let capture = try await service(.display)
        let url = host.root.appendingPathComponent("display.mp4")
        var finished: URL?
        capture.onFinished = { url, _, _, _ in finished = url }
        await capture.start(to: url)
        XCTAssertTrue(capture.isRecording, capture.errorMessage ?? "")
        guard capture.isRecording else { return }
        try await Task.sleep(nanoseconds: 1_500_000_000)
        await capture.stop()
        XCTAssertEqual(finished, url)
        XCTAssertNil(capture.errorMessage)
        let image = try await frame(url, at: 0.5)
        let display = try XCTUnwrap(capture.selectedSource?.display)
        XCTAssertEqual(image.width, display.width); XCTAssertEqual(image.height, display.height)
        // The helper's blue content must remain visible where the excluded red window is on screen.
        assertColor(image, channel: 2, x: 280 / Double(display.width), y: 1 - 250 / Double(display.height))
    }

    func testRegionCaptureUsesSelectedRectangle() async throws {
        let host = try Host(); defer { host.close() }
        try await host.command()
        let capture = try await service(.region)
        capture.selectRegion(CGRect(x: 120, y: 120, width: 60, height: 40))
        XCTAssertTrue(capture.canStartWithSelection)
        let url = host.root.appendingPathComponent("region.mp4")
        var finished: URL?
        capture.onFinished = { url, _, _, _ in finished = url }
        await capture.start(to: url)
        XCTAssertTrue(capture.isRecording, capture.errorMessage ?? "")
        guard capture.isRecording else { return }
        try await Task.sleep(nanoseconds: 1_500_000_000)
        await capture.stop()
        XCTAssertEqual(finished, url)
        XCTAssertNil(capture.errorMessage)
        let image = try await frame(url, at: 0.5)
        XCTAssertEqual(image.width, 60); XCTAssertEqual(image.height, 40)
        assertColor(image, channel: 1)
    }

    func testWindowCursorAndClicksFollowMovementAndIgnoreCover() async throws {
        let host = try Host(); defer { host.close() }
        guard CGPreflightPostEventAccess() else {
            throw XCTSkip("Hosted runner does not allow synthetic mouse events; no permission is requested.")
        }
        try await host.command()
        let capture = try await service(.window)
        let url = host.root.appendingPathComponent("cursor.mp4")
        var clicks: [ClickSample] = []
        var cursor: CursorTrack?
        capture.onFinished = { _, recorded, track, _ in clicks = recorded; cursor = track }
        func click(x: Double, y: Double) async throws {
            let point = CGPoint(x: x, y: y)
            CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
            try await Task.sleep(nanoseconds: 300_000_000)
            CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
            CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
            try await Task.sleep(nanoseconds: 500_000_000)
        }
        await capture.start(to: url)
        XCTAssertTrue(capture.isRecording, capture.errorMessage ?? "")
        guard capture.isRecording else { return }
        try await click(x: 400, y: 325)
        try await host.command(x: 460, y: 300)
        try await click(x: 760, y: 525)
        try await host.command(x: 460, y: 300, cover: true)
        try await click(x: 760, y: 525)
        await capture.stop()
        XCTAssertNil(capture.errorMessage)
        XCTAssertEqual(clicks.count, 2, "Covered-window click must be ignored")
        for sample in clicks {
            XCTAssertEqual(sample.x, 0.75, accuracy: 0.02)
            XCTAssertEqual(sample.y, 0.75, accuracy: 0.02)
        }
        let track = try XCTUnwrap(cursor, "The hosted system must provide separate cursor metadata")
        XCTAssertTrue(track.samples.contains { $0.visible && abs($0.x - 0.75) < 0.02 && abs($0.y - 0.75) < 0.02 })
        XCTAssertFalse(try XCTUnwrap(track.samples.last).visible)
        var project = Project(duration: capture.elapsed, trimEnd: capture.elapsed, clicks: clicks)
        project.generateZooms()
        XCTAssertFalse(project.zooms.isEmpty)
        for zoom in project.zooms {
            XCTAssertEqual(zoom.x, 0.75, accuracy: 0.02)
            XCTAssertEqual(zoom.y, 0.75, accuracy: 0.02)
        }
    }
}
