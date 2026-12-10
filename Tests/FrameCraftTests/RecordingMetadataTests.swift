import AppKit
import CoreImage
import XCTest
@testable import FrameCraft

final class RecordingMetadataTests: XCTestCase {
    func testRegionAndWindowCoordinatesAcrossNegativeMonitorOrigins() throws {
        for origin in [CGPoint.zero, CGPoint(x: -1920, y: -200), CGPoint(x: 2560, y: 1200)] {
            let rect = CGRect(x: origin.x + 120, y: origin.y + 80, width: 640, height: 360)
            for fraction in [0.01, 0.5, 0.99] {
                let click = CGPoint(x: rect.minX + fraction * rect.width, y: rect.minY + fraction * rect.height)
                let sample = try XCTUnwrap(CaptureCoordinates.sample(time: 1, location: click, bounds: rect, occluded: false))
                XCTAssertEqual(sample.x, fraction, accuracy: 1e-10)
                XCTAssertEqual(sample.y, fraction, accuracy: 1e-10)
                XCTAssertTrue(sample.visible)
            }
            let outside = try XCTUnwrap(CaptureCoordinates.sample(time: 2,
                location: CGPoint(x: rect.minX - 1, y: rect.midY), bounds: rect, occluded: false))
            XCTAssertFalse(outside.visible)
            var clicks = CaptureClicks()
            clicks.observeNative(outside)
            XCTAssertTrue(clicks.resolved.isEmpty)
            let covered = try XCTUnwrap(CaptureCoordinates.sample(time: 3,
                location: CGPoint(x: rect.midX, y: rect.midY), bounds: rect, occluded: true, appearance: 0))
            XCTAssertFalse(covered.visible)
            XCTAssertNil(covered.appearance)
        }
    }

    @MainActor
    func testMacCursorArtworkRoundTripAndDeduplication() throws {
        _ = NSApplication.shared
        var recorder = CursorAppearanceRecorder()
        let cursors: [NSCursor] = [NSCursor.iBeam, .pointingHand, .resizeLeftRight, .resizeUpDown]
        XCTAssertEqual(cursors.count, 4)
        for cursor in cursors {
            let id = try XCTUnwrap(recorder.record(cursor))
            let appearance = recorder.appearances[id]
            XCTAssertEqual(appearance.hotSpot, cursor.hotSpot)
            XCTAssertEqual(appearance.pointSize, cursor.image.size)
            XCTAssertNotNil(appearance.image())
            XCTAssertTrue(appearance.isValid)
            XCTAssertEqual(recorder.record(cursor), id)
            let decoded = try JSONDecoder().decode(CursorAppearance.self, from: JSONEncoder().encode(appearance))
            XCTAssertEqual(decoded, appearance)
        }
        XCTAssertEqual(recorder.appearances.count, 4)
    }

    func testCursorShapeSwitchesOnTimestampAndPreservesRetinaHotspot() throws {
        let red = CursorAppearance(width: 8, height: 8, pointSize: CGSize(width: 4, height: 4),
            hotSpot: CGPoint(x: 1, y: 1), pixels: Data(Array(repeating: [UInt8(255), 0, 0, 255], count: 64).flatMap { $0 }))
        let green = CursorAppearance(width: 8, height: 8, pointSize: CGSize(width: 4, height: 4),
            hotSpot: CGPoint(x: 3, y: 3), pixels: Data(Array(repeating: [UInt8(0), 255, 0, 255], count: 64).flatMap { $0 }))
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 100)
        let samples = [
            CursorSample(time: 0, x: 0.5, y: 0.5, appearance: 0),
            CursorSample(time: 0.1, x: 0.5, y: 0.5, appearance: 1),
            CursorSample(time: 0.2, x: 0.5, y: 0.5, visible: false)]
        var project = Project(duration: 1, trimEnd: 1, padding: 0, cornerRadius: 0)
        project.cursor = CursorTrack(samples: samples, smoothing: 0, size: 1, highlightClicks: false,
                                     appearances: [red, green], capturePointSize: CGSize(width: 100, height: 50))
        XCTAssertTrue(project.cursor!.validAppearances)
        let render = VideoRenderer.screenRenderer(project: project, canvas: bounds, sourceBounds: bounds)
        let background = CIImage(color: .black).cropped(to: bounds), context = CIContext()
        let before = try XCTUnwrap(context.createCGImage(render(background, 0.099), from: bounds))
        let after = try XCTUnwrap(context.createCGImage(render(background, 0.1), from: bounds))
        XCTAssertGreaterThan(AcceptanceFixture.pixel(before, x: 0.515, y: 0.46)[0], 240)
        XCTAssertLessThan(AcceptanceFixture.pixel(before, x: 0.48, y: 0.53)[0], 10)
        XCTAssertGreaterThan(AcceptanceFixture.pixel(after, x: 0.48, y: 0.53)[1], 240)
        let hidden = try XCTUnwrap(context.createCGImage(render(background, 0.2), from: bounds))
        XCTAssertEqual(AcceptanceFixture.pixel(hidden)[0...2], [0, 0, 0])
        var invalid = project.cursor!
        invalid.samples[0].appearance = 2
        XCTAssertFalse(invalid.validAppearances)
    }

    func testCaptionValidationAndTimedPixels() throws {
        var project = Project(duration: 4, trimEnd: 4)
        let cue = Caption(start: 1, end: 2, text: "FrameCraft ÄÖÜ — 123")
        project.captions = [cue]
        XCTAssertTrue(project.validCaptions)
        XCTAssertEqual(project.requiredVersion, 4)
        let bounds = CGRect(x: 0, y: 0, width: 640, height: 360)
        let background = CIImage(color: .red).cropped(to: bounds)
        let renderer = CaptionRenderer(project: project, canvas: bounds)
        let context = CIContext()
        func bytes(_ time: Double) throws -> Data {
            let image = try XCTUnwrap(context.createCGImage(renderer.draw(on: background, at: time), from: bounds))
            return try XCTUnwrap(image.dataProvider?.data) as Data
        }
        XCTAssertEqual(try bytes(0.9), try bytes(2))
        XCTAssertNotEqual(try bytes(1.5), try bytes(0.9))
        project.captions = [cue, Caption(start: 1.5, end: 3, text: "Overlap")]
        XCTAssertFalse(project.validCaptions)
        project.captions = [Caption(start: 1, end: 5, text: "Out of range")]
        XCTAssertFalse(project.validCaptions)
        project.captions = [Caption(start: 1, end: 2, text: "   ")]
        XCTAssertFalse(project.validCaptions)
    }
}
