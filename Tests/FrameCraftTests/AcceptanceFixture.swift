import AVFoundation
import CoreImage
import XCTest
@testable import FrameCraft

/// Deterministic generated media. Never reads a device or an existing user recording.
struct AcceptanceFixture {
    let root: URL
    let source: URL
    let camera: URL

    static func make() async throws -> Self {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("FrameCraft-acceptance-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        do {
            let video = root.appendingPathComponent("picture.mov")
            try await movie(video, colors: [.red, .green, .blue])
            let audio = root.appendingPathComponent("sound.wav")
            try wave().write(to: audio)
            let composition = AVMutableComposition()
            let sourceVideo = AVURLAsset(url: video), sourceAudio = AVURLAsset(url: audio)
            for (asset, type) in [(sourceVideo, AVMediaType.video), (sourceAudio, AVMediaType.audio)] {
                let tracks = try await asset.loadTracks(withMediaType: type)
                let input = try XCTUnwrap(tracks.first)
                let target = try XCTUnwrap(composition.addMutableTrack(withMediaType: type, preferredTrackID: kCMPersistentTrackID_Invalid))
                try target.insertTimeRange(CMTimeRange(start: .zero, duration: CMTime(seconds: 3, preferredTimescale: 600)), of: input, at: .zero)
            }
            let source = root.appendingPathComponent("source.mov")
            let session = try XCTUnwrap(AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough))
            try await session.export(to: source, as: .mov)
            let camera = WebcamOverlay.movie(for: source)
            try await movie(camera, colors: [.white, .black, .white])
            return Self(root: root, source: source, camera: camera)
        } catch {
            try? FileManager.default.removeItem(at: root)
            throw error
        }
    }

    func remove() { try? FileManager.default.removeItem(at: root) }

    static func movie(_ url: URL, colors: [CIColor]) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 320, AVVideoHeightKey: 180])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 320, kCVPixelBufferHeightKey as String: 180,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:]])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? RenderError.exportUnavailable }
        writer.startSession(atSourceTime: .zero)
        let context = CIContext()
        for i in 0..<(colors.count * 30) {
            var attempts = 0
            while !input.isReadyForMoreMediaData {
                try Task.checkCancellation()
                if writer.status == .failed { throw writer.error ?? RenderError.exportUnavailable }
                attempts += 1
                guard attempts < 5000 else { throw RenderError.failed("Fixture writer stalled") }
                try await Task.sleep(for: .milliseconds(2))
            }
            var buffer: CVPixelBuffer?
            let pool = try XCTUnwrap(adaptor.pixelBufferPool)
            XCTAssertEqual(CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer), kCVReturnSuccess)
            let pixels = try XCTUnwrap(buffer)
            context.render(CIImage(color: colors[i / 30]), to: pixels,
                           bounds: CGRect(x: 0, y: 0, width: 320, height: 180), colorSpace: CGColorSpaceCreateDeviceRGB())
            guard adaptor.append(pixels, withPresentationTime: CMTime(value: Int64(i), timescale: 30)) else {
                throw writer.error ?? RenderError.exportUnavailable
            }
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(seconds: Double(colors.count), preferredTimescale: 600))
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? RenderError.exportUnavailable }
    }

    private static func wave() -> Data {
        var data = Data()
        func ascii(_ text: String) { data.append(contentsOf: text.utf8) }
        func u16(_ n: UInt16) { data.append(UInt8(n & 255)); data.append(UInt8(n >> 8)) }
        func u32(_ n: UInt32) { u16(UInt16(n & 65535)); u16(UInt16(n >> 16)) }
        let count = 3 * 48000
        ascii("RIFF"); u32(UInt32(36 + count * 2)); ascii("WAVEfmt "); u32(16)
        u16(1); u16(1); u32(48000); u32(96000); u16(2); u16(16)
        ascii("data"); u32(UInt32(count * 2))
        for i in 0..<count {
            let frequency = Double(i / 48000 + 1) * 440
            let sample = Int16(sin(Double(i) / 48000 * 2 * .pi * frequency) * 12000)
            u16(UInt16(bitPattern: sample))
        }
        return data
    }

    static func frame(_ asset: AVAsset, at seconds: Double, composition: AVVideoComposition? = nil) async throws -> CGImage {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.videoComposition = composition
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        return try await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 60000)).image
    }

    static func pixel(_ image: CGImage, x: Double = 0.5, y: Double = 0.5) -> [Int] {
        let bounds = CGRect(x: x * Double(image.width), y: y * Double(image.height), width: 1, height: 1)
        var bytes = [UInt8](repeating: 0, count: 4)
        CIContext().render(CIImage(cgImage: image), toBitmap: &bytes, rowBytes: 4, bounds: bounds,
                           format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        return bytes.map(Int.init)
    }

    static func pcm(_ url: URL, start: Double, length: Double = 0.25) async throws -> [Int16] {
        let asset = AVURLAsset(url: url)
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        let matchingReader = try AVAssetReader(asset: asset)
        let track = try XCTUnwrap(tracks.first)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
        matchingReader.timeRange = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 48000),
                                               duration: CMTime(seconds: length, preferredTimescale: 48000))
        matchingReader.add(output)
        guard matchingReader.startReading() else { throw matchingReader.error ?? RenderError.exportUnavailable }
        var result: [Int16] = []
        while let sample = output.copyNextSampleBuffer() {
            let block = try XCTUnwrap(CMSampleBufferGetDataBuffer(sample))
            var bytes = [UInt8](repeating: 0, count: CMBlockBufferGetDataLength(block))
            let status = CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: bytes.count, destination: &bytes)
            XCTAssertEqual(status, kCMBlockBufferNoErr)
            for index in stride(from: 0, to: bytes.count - 1, by: 2) {
                result.append(Int16(bitPattern: UInt16(bytes[index]) | UInt16(bytes[index + 1]) << 8))
            }
        }
        XCTAssertEqual(matchingReader.status, .completed)
        return result
    }

    static func frequency(_ values: [Int16], sampleRate: Double = 48000, channels: Int = 2) -> Double {
        let mono = stride(from: 0, to: values.count, by: channels).map { values[$0] }
        let rising = zip(mono, mono.dropFirst()).filter { $0 <= 0 && $1 > 0 }.count
        return Double(rising) / (Double(mono.count) / sampleRate)
    }
}
