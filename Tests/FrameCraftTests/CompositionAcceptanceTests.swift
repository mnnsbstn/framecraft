import AVFoundation
import CoreImage
import XCTest
@testable import FrameCraft

@MainActor
final class CompositionAcceptanceTests: XCTestCase {
    func testCustomCompositionConfigurationAndRawFixture() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        let raw = AVURLAsset(url: fixture.source)
        let rawFrame = try await AcceptanceFixture.frame(raw, at: 0.5)
        XCTAssertGreaterThan(AcceptanceFixture.pixel(rawFrame)[0], 220)
        let source = CutSource(project: Project(duration: 3, trimEnd: 3), ext: "mov", url: fixture.source)
        var project = Project(duration: 1, trimEnd: 1)
        project.cuts = CutList(sources: [source], segments: [CutSegment(sourceID: source.id, start: 0, end: 1)])
        let movie = try await EditedMovie.prepare(source: fixture.source, project: project)
        let duration = try await movie.asset.load(.duration)
        let tracks = try await movie.asset.load(.tracks)
        print("Composition tracks", tracks.map { ($0.trackID, $0.mediaType.rawValue) })
        print("Composition frame", movie.composition.frameDuration, "render", movie.composition.renderSize,
              "scale", movie.composition.renderScale, "timing", movie.composition.sourceTrackIDForFrameTiming,
              "compositor", String(describing: movie.composition.customVideoCompositorClass))
        for instruction in movie.composition.instructions {
            print("Instruction", instruction.timeRange, "requires", String(describing: instruction.requiredSourceTrackIDs))
        }
        XCTAssertTrue(movie.composition.isValid(for: tracks, assetDuration: duration,
            timeRange: CMTimeRange(start: .zero, duration: duration), validationDelegate: nil))
        _ = try await AcceptanceFixture.frame(movie.asset, at: 0.5, composition: movie.composition)
    }

    func testWebcamOffsetClippingAndHiddenOverlay() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        var original = Project(duration: 3, trimEnd: 3, padding: 0, cornerRadius: 0)
        original.webcam = WebcamOverlay(startOffset: 0.5)
        for enabled in [true, false] {
            original.webcam?.enabled = enabled
            let movie = try await EditedMovie.prepare(source: fixture.source, project: original, size: CGSize(width: 640, height: 360))
            for (time, cameraWhite) in [(0.2, false), (0.8, true), (1.8, false)] {
                let frame = try await AcceptanceFixture.frame(movie.asset, at: time, composition: movie.composition)
                let pixel = AcceptanceFixture.pixel(frame, x: 0.913, y: 0.155)
                if enabled && cameraWhite {
                    XCTAssertGreaterThan(pixel[0], 220)
                    XCTAssertGreaterThan(pixel[1], 220)
                    XCTAssertGreaterThan(pixel[2], 220)
                } else if enabled && time > 0.5 {
                    XCTAssertLessThan(pixel[0] + pixel[1] + pixel[2], 35)
                } else {
                    XCTAssertGreaterThan(pixel[time < 1 ? 0 : 1], 220)
                }
            }
        }
        original.webcam = WebcamOverlay(startOffset: -1)
        let negative = try await EditedMovie.prepare(source: fixture.source, project: original, size: CGSize(width: 640, height: 360))
        let frame = try await AcceptanceFixture.frame(negative.asset, at: 0.5, composition: negative.composition)
        XCTAssertLessThan(AcceptanceFixture.pixel(frame, x: 0.913, y: 0.155)[0], 20)
        let afterCameraEnd = try await AcceptanceFixture.frame(negative.asset, at: 2.5, composition: negative.composition)
        XCTAssertGreaterThan(AcceptanceFixture.pixel(afterCameraEnd, x: 0.913, y: 0.155)[2], 220)
    }

    func testMultiSourcePreviewAndExportAgreeWithCaptionsCursorAndCamera() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        var original = Project(duration: 3, trimEnd: 3, padding: 0, cornerRadius: 0)
        original.webcam = WebcamOverlay(startOffset: 0.25)
        original.captions = [Caption(start: 2.2, end: 2.8, text: "FrameCraft Export")]
        original.captionStyle = .top
        original.cursor = CursorTrack(samples: (0...180).map {
            CursorSample(time: Double($0) / 60, x: 0.3, y: 0.5)
        }, smoothing: 0, size: 2)
        original.zooms = [ZoomRegion(start: 2, end: 3, scale: 1.6, x: 0.3, y: 0.5)]
        original.version = original.requiredVersion
        let first = CutSource(project: original, ext: "mov", url: fixture.source)
        let otherURL = fixture.root.appendingPathComponent("other.mov")
        try await AcceptanceFixture.movie(otherURL, colors: [.green, .red, .blue])
        let second = CutSource(project: Project(duration: 3, trimEnd: 3), ext: "mov", url: otherURL)
        var sequence = Project(duration: 2, trimEnd: 2, padding: 0, cornerRadius: 0)
        sequence.cuts = CutList(sources: [first, second], segments: [
            CutSegment(sourceID: first.id, start: 2, end: 3), CutSegment(sourceID: second.id, start: 0, end: 1)])
        sequence.version = sequence.requiredVersion
        let settings = ExportSettings(resolution: .hd)
        let movie = try await EditedMovie.prepare(source: fixture.source, project: sequence, size: settings.size(for: sequence.format))
        let exporter = ExportService(), destination = fixture.root.appendingPathComponent("combined.mp4")
        let success = await exporter.export(source: fixture.source, project: sequence, destination: destination, settings: settings)
        XCTAssertTrue(success, exporter.errorMessage ?? "")
        guard success else { return }
        let output = AVURLAsset(url: destination)
        for time in [0.1, 0.5, 0.9, 1.5] {
            let preview = try await AcceptanceFixture.frame(movie.asset, at: time, composition: movie.composition)
            let exported = try await AcceptanceFixture.frame(output, at: time)
            XCTAssertLessThan(meanDifference(preview, exported), 6, "Preview/export mismatch at \(time)")
        }
        let originalMovie = try await EditedMovie.prepare(source: fixture.source, project: original, size: settings.size(for: original.format))
        let originalFrame = try await AcceptanceFixture.frame(originalMovie.asset, at: 2.5, composition: originalMovie.composition)
        let cutFrame = try await AcceptanceFixture.frame(movie.asset, at: 0.5, composition: movie.composition)
        XCTAssertLessThan(meanDifference(originalFrame, cutFrame), 1)
        let secondFrame = try await AcceptanceFixture.frame(output, at: 1.5)
        XCTAssertGreaterThan(AcceptanceFixture.pixel(secondFrame)[1], 220)
    }

    func testSourceMuteAndMasterMuteInMixedTimeline() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        let audible = CutSource(project: Project(duration: 3, trimEnd: 3), ext: "mov", url: fixture.source)
        let silent = CutSource(project: Project(duration: 3, trimEnd: 3, muted: true), ext: "mov", url: fixture.source)
        var project = Project(duration: 2, trimEnd: 2)
        project.cuts = CutList(sources: [silent, audible], segments: [
            CutSegment(sourceID: silent.id, start: 0, end: 1),
            CutSegment(sourceID: audible.id, start: 1, end: 2)])
        let exporter = ExportService()
        let url = fixture.root.appendingPathComponent("silence.mp4")
        let success = await exporter.export(source: fixture.source, project: project, destination: url, settings: ExportSettings(resolution: .hd))
        XCTAssertTrue(success, exporter.errorMessage ?? "")
        guard success else { return }
        let silence = try await AcceptanceFixture.pcm(url, start: 0.3)
        XCTAssertTrue(silence.isEmpty || silence.allSatisfy { abs(Int($0)) < 100 })
        let tone = try await AcceptanceFixture.pcm(url, start: 1.3)
        XCTAssertEqual(AcceptanceFixture.frequency(tone), 880, accuracy: 12)
    }

    func testRotatedSourceUsesItsOwnAspectRatioInSequence() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        let asset = AVURLAsset(url: fixture.source)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        let composition = AVMutableComposition()
        let track = try XCTUnwrap(composition.addMutableTrack(withMediaType: .video, preferredTrackID: 1))
        try track.insertTimeRange(CMTimeRange(start: .zero, duration: CMTime(seconds: 3, preferredTimescale: 600)),
                                  of: try XCTUnwrap(tracks.first), at: .zero)
        track.preferredTransform = CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 180, ty: 0)
        let url = fixture.root.appendingPathComponent("portrait.mov")
        let writer = try XCTUnwrap(AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough))
        try await writer.export(to: url, as: .mov)
        let source = CutSource(project: Project(duration: 3, trimEnd: 3), ext: "mov", url: url)
        var sequence = Project(duration: 1, trimEnd: 1, padding: 0, cornerRadius: 0)
        sequence.cuts = CutList(sources: [source], segments: [CutSegment(sourceID: source.id, start: 2, end: 3)])
        let movie = try await EditedMovie.prepare(source: url, project: sequence, size: CGSize(width: 640, height: 360))
        let frame = try await AcceptanceFixture.frame(movie.asset, at: 0.5, composition: movie.composition)
        XCTAssertGreaterThan(AcceptanceFixture.pixel(frame)[2], 220)
        XCTAssertLessThan(AcceptanceFixture.pixel(frame, x: 0.1)[2], 200)
    }

    private func meanDifference(_ first: CGImage, _ second: CGImage) -> Double {
        let size = CGRect(x: 0, y: 0, width: 320, height: 180)
        let context = CIContext()
        func pixels(_ image: CGImage) -> [UInt8] {
            let ci = CIImage(cgImage: image).transformed(by: CGAffineTransform(
                scaleX: size.width / Double(image.width), y: size.height / Double(image.height)))
            var bytes = [UInt8](repeating: 0, count: 320 * 180 * 4)
            context.render(ci, toBitmap: &bytes, rowBytes: 320 * 4, bounds: size, format: .RGBA8,
                           colorSpace: CGColorSpaceCreateDeviceRGB())
            return bytes
        }
        let a = pixels(first), b = pixels(second)
        return Double(zip(a, b).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }) / Double(a.count)
    }
}
