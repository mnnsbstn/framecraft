import AVFoundation
import ImageIO
import XCTest
@testable import FrameCraft

@MainActor
final class TimelineAcceptanceTests: XCTestCase {
    private func project(_ fixture: AcceptanceFixture) -> Project {
        let original = Project(duration: 3, trimEnd: 3, padding: 0, cornerRadius: 0)
        let source = CutSource(project: original, ext: "mov", url: fixture.source)
        let cuts = CutList(sources: [source], segments: [
            CutSegment(sourceID: source.id, start: 2, end: 3),
            CutSegment(sourceID: source.id, start: 0, end: 1)])
        var edit = original
        edit.duration = 2; edit.trimEnd = 2
        edit.cuts = cuts
        edit.version = edit.requiredVersion
        return edit
    }

    func testSplitRemoveMoveAndUndoKeepSourceTimeAndMetadata() throws {
        let store = StudioStore()
        store.sourceURL = URL(fileURLWithPath: "/unused/recording.mov")
        store.project = Project(duration: 10, trimStart: 2, trimEnd: 9,
                                clicks: [ClickSample(time: 5, x: 0.3, y: 0.7)])
        store.project.generateZooms()
        let original = store.project
        store.currentTime = 4
        store.splitClip()
        var cuts = try XCTUnwrap(store.project.cuts)
        XCTAssertEqual(cuts.segments.map(\.start), [2, 4])
        XCTAssertEqual(cuts.segments.map(\.end), [4, 9])
        XCTAssertEqual(store.currentTime, 2)
        XCTAssertEqual(cuts.sources[0].project.clicks, original.clicks)
        XCTAssertEqual(cuts.sources[0].project.zooms, original.zooms)
        store.currentTime = 4
        store.splitClip()
        cuts = try XCTUnwrap(store.project.cuts)
        XCTAssertEqual(cuts.segments.map(\.start), [2, 4, 6])
        store.selectedSegment = cuts.segments[1].id
        store.changeSegment(move: nil)
        cuts = try XCTUnwrap(store.project.cuts)
        XCTAssertEqual(cuts.segments.map(\.start), [2, 6])
        XCTAssertEqual(store.project.duration, 5)
        store.changeSegment(move: -1)
        XCTAssertEqual(store.project.cuts?.segments.map(\.start), [6, 2])
        store.undoEdit()
        XCTAssertEqual(store.project.cuts?.segments.map(\.start), [2, 6])
        store.undoEdit()
        XCTAssertEqual(store.project.cuts?.segments.map(\.start), [2, 4, 6])
        store.undoEdit()
        store.undoEdit()
        XCTAssertEqual(store.project, original)
        XCTAssertEqual(store.currentTime, 4)
    }

    func testSequenceRejectsTheSingleSourceZoomCommand() {
        let store = StudioStore()
        store.sourceURL = URL(fileURLWithPath: "/unused/recording.mov")
        store.project = Project(duration: 4, trimEnd: 4)
        store.currentTime = 2
        store.splitClip()
        let before = store.project
        store.addZoom()
        XCTAssertEqual(store.project, before)
        XCTAssertNil(store.selectedZoom)
    }

    func testMovedPackageReopensWithCameraCursorAndCaptions() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        var edit = project(fixture)
        edit.cuts?.sources[0].project.webcam = WebcamOverlay(startOffset: 0.25)
        edit.cuts?.sources[0].project.captions = [Caption(start: 2.2, end: 2.8, text: "Gespeichert")]
        edit.cuts?.sources[0].project.cursor = CursorTrack(samples: [
            CursorSample(time: 0, x: 0.2, y: 0.3), CursorSample(time: 2.9, x: 0.6, y: 0.7)])
        edit.cuts?.sources[0].project.version = 4
        let folder = fixture.root.appendingPathComponent("edit.framecraft")
        _ = try await ProjectPersistence.shared.save(project: edit, source: fixture.source, folder: folder)
        let manifest = try Data(contentsOf: folder.appendingPathComponent("project.json"))
        XCTAssertFalse(String(decoding: manifest, as: UTF8.self).contains(fixture.root.path))
        let moved = fixture.root.appendingPathComponent("relocated.framecraft")
        try FileManager.default.moveItem(at: folder, to: moved)
        let store = StudioStore()
        try await store.openProject(at: moved)
        let cuts = try XCTUnwrap(store.project.cuts)
        XCTAssertEqual(cuts.segments, edit.cuts?.segments)
        XCTAssertEqual(cuts.sources[0].project, edit.cuts?.sources[0].project)
        XCTAssertEqual(cuts.sources[0].url, moved.appendingPathComponent("source.mov"))
        let movie = try await EditedMovie.prepare(source: try XCTUnwrap(store.sourceURL), project: store.project)
        _ = try await AcceptanceFixture.frame(movie.asset, at: 0.5, composition: movie.composition)
        XCTAssertTrue(store.saved)
    }

    func testSequenceSaveRollbackPreservesMetadataAndRemovesNewMedia() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        var edit = project(fixture)
        let folder = fixture.root.appendingPathComponent("edit.framecraft")
        let media = try await ProjectPersistence.shared.save(project: edit, source: fixture.source, folder: folder)
        edit.cuts?.sources[0].url = media
        let before = try Data(contentsOf: folder.appendingPathComponent("project.json"))
        let second = CutSource(project: Project(duration: 3, trimEnd: 3), ext: "mov", url: fixture.source)
        edit.cuts?.sources.append(second)
        edit.cuts?.segments.append(CutSegment(sourceID: second.id, start: 0, end: 1))
        edit.duration = 3; edit.trimEnd = 3
        let failing = ProjectPersistence { _, _ in throw CocoaError(.fileWriteOutOfSpace) }
        do {
            _ = try await failing.save(project: edit, source: media, folder: folder)
            XCTFail("Expected disk full")
        } catch { XCTAssertTrue(StorageFailure.message(for: error).contains("Speicherplatz")) }
        XCTAssertEqual(try Data(contentsOf: folder.appendingPathComponent("project.json")), before)
        XCTAssertEqual(Set(try FileManager.default.contentsOfDirectory(atPath: folder.path)), ["source.mov", "project.json"])
        _ = try await ProjectPersistence.shared.save(project: edit, source: media, folder: folder)
        let store = StudioStore()
        try await store.openProject(at: folder)
        XCTAssertEqual(store.project.cuts?.sources.count, 2)
        XCTAssertEqual(store.project.duration, 3)
    }

    func testCutExportPreservesPictureOrderAndAudioFrequencies() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        let edit = project(fixture)
        let destination = fixture.root.appendingPathComponent("cut.mp4")
        let settings = ExportSettings(resolution: .hd)
        let exporter = ExportService()
        let success = await exporter.export(source: fixture.source, project: edit, destination: destination, settings: settings)
        XCTAssertTrue(success, exporter.errorMessage ?? "")
        guard success else { return }
        let output = AVURLAsset(url: destination)
        let duration = try await output.load(.duration).seconds
        XCTAssertEqual(duration, 2, accuracy: 1.0 / 30)
        for (t, channel, frequency) in [(0.4, 2, 1320.0), (1.4, 0, 440.0)] {
            let frame = try await AcceptanceFixture.frame(output, at: t)
            let pixel = AcceptanceFixture.pixel(frame)
            XCTAssertGreaterThan(pixel[channel], 220, "\(pixel) at \(t)")
            let sourceTime = t < 1 ? t + 2 : t - 1
            let reference = try await AcceptanceFixture.frame(AVURLAsset(url: fixture.source), at: sourceTime)
            let expected = AcceptanceFixture.pixel(reference)
            for component in 0..<3 {
                XCTAssertEqual(Double(pixel[component]), Double(expected[component]), accuracy: 10,
                               "Color changed after cutting at \(t)")
            }
            let samples = try await AcceptanceFixture.pcm(destination, start: t)
            XCTAssertGreaterThan(samples.count, 20000)
            XCTAssertEqual(AcceptanceFixture.frequency(samples), frequency, accuracy: 12)
        }
        let reader = try AVAssetReader(asset: output)
        let tracks = try await output.loadTracks(withMediaType: .video)
        let frames = AVAssetReaderTrackOutput(track: try XCTUnwrap(tracks.first),
            outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
        reader.add(frames); XCTAssertTrue(reader.startReading())
        var count = 0, previous = -1.0
        while let sample = frames.copyNextSampleBuffer() {
            XCTAssertGreaterThan(sample.presentationTimeStamp.seconds, previous)
            previous = sample.presentationTimeStamp.seconds
            count += 1
        }
        XCTAssertEqual(reader.status, .completed)
        XCTAssertEqual(count, 60)
    }

    func testMutedSequenceAndGIFExport() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        var edit = project(fixture)
        edit.muted = true
        let exporter = ExportService()
        let mp4 = fixture.root.appendingPathComponent("muted.mp4")
        let success = await exporter.export(source: fixture.source, project: edit, destination: mp4,
                                             settings: ExportSettings(resolution: .hd))
        XCTAssertTrue(success, exporter.errorMessage ?? "")
        let audio = try await AVURLAsset(url: mp4).loadTracks(withMediaType: .audio)
        XCTAssertTrue(audio.isEmpty)
        let gif = fixture.root.appendingPathComponent("cut.gif")
        let madeGIF = await exporter.export(source: fixture.source, project: edit, destination: gif,
                                            settings: ExportSettings(format: .gif))
        XCTAssertTrue(madeGIF, exporter.errorMessage ?? "")
        let images = try XCTUnwrap(CGImageSourceCreateWithURL(gif as CFURL, nil))
        XCTAssertEqual(CGImageSourceGetCount(images), 20)
        let first = try XCTUnwrap(CGImageSourceCreateImageAtIndex(images, 4, nil))
        let second = try XCTUnwrap(CGImageSourceCreateImageAtIndex(images, 14, nil))
        XCTAssertGreaterThan(AcceptanceFixture.pixel(first)[2], 220)
        XCTAssertGreaterThan(AcceptanceFixture.pixel(second)[0], 220)
    }

    func testMissingMediaOrUnknownVersionKeepsTheOpenProject() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        var edit = project(fixture)
        let folder = fixture.root.appendingPathComponent("invalid.framecraft")
        _ = try await ProjectPersistence.shared.save(project: edit, source: fixture.source, folder: folder)
        let store = StudioStore()
        store.project = Project(title: "Keep my current work", duration: 7, trimEnd: 7)
        let previous = store.project
        edit.version = 999
        try JSONEncoder().encode(SavedProject(project: edit, mediaFilename: "source.mov"))
            .write(to: folder.appendingPathComponent("project.json"))
        do { try await store.openProject(at: folder); XCTFail("Unknown format accepted") } catch {}
        XCTAssertEqual(store.project, previous)
        edit.version = edit.requiredVersion
        try JSONEncoder().encode(SavedProject(project: edit, mediaFilename: "source.mov"))
            .write(to: folder.appendingPathComponent("project.json"))
        try FileManager.default.removeItem(at: folder.appendingPathComponent("source.mov"))
        do { try await store.openProject(at: folder); XCTFail("Missing media accepted") } catch {}
        XCTAssertEqual(store.project, previous)
    }

    func testLegacyProjectStillOpensAndMissingCameraRollsBackSave() async throws {
        let fixture = try await AcceptanceFixture.make()
        defer { fixture.remove() }
        let folder = fixture.root.appendingPathComponent("legacy.framecraft")
        let legacy = Project(duration: 3, trimStart: 0.3, trimEnd: 2.5)
        _ = try await ProjectPersistence.shared.save(project: legacy, source: fixture.source, folder: folder)
        let store = StudioStore()
        try await store.openProject(at: folder)
        XCTAssertEqual(store.project, legacy)
        XCTAssertEqual(store.currentTime, 0.3)
        var edit = project(fixture)
        edit.cuts?.sources[0].project.webcam = WebcamOverlay(startOffset: 0)
        edit.cuts?.sources[0].project.version = 2
        try FileManager.default.removeItem(at: fixture.camera)
        let incomplete = fixture.root.appendingPathComponent("incomplete.framecraft")
        do {
            _ = try await ProjectPersistence.shared.save(project: edit, source: fixture.source, folder: incomplete)
            XCTFail("Missing camera was accepted")
        } catch {}
        XCTAssertFalse(FileManager.default.fileExists(atPath: incomplete.path))
        XCTAssertFalse(try FileManager.default.contentsOfDirectory(atPath: fixture.root.path).contains { $0.hasPrefix(".framecraft-") })
    }

    func testRejectsBrokenReferencesNestedSequencesAndInvalidCuts() throws {
        let source = CutSource(project: Project(duration: 3, trimEnd: 3), ext: "mov")
        let good = CutList(sources: [source], segments: [CutSegment(sourceID: source.id, start: 0, end: 1)])
        for range in [(-1.0, 1.0), (2, 1), (0, 4), (0, Double.infinity)] {
            var bad = good
            bad.segments[0].start = range.0; bad.segments[0].end = range.1
            XCTAssertThrowsError(try bad.validate())
        }
        var bad = good
        bad.sources.append(source)
        XCTAssertThrowsError(try bad.validate())
        bad = good; bad.sources[0].project.cuts = good
        XCTAssertThrowsError(try bad.validate())
        bad = good; bad.segments[0] = CutSegment(sourceID: UUID(), start: 0, end: 1)
        XCTAssertThrowsError(try bad.validate())
    }
}
