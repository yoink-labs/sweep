#if DEBUG
import AVFoundation
import Photos
import UIKit

/// A deterministic scan for UI tests and previews. Asset ids encode what to
/// draw (`preview-scene-12-1`), so thumbnails need no PhotoKit at all.
final class PreviewScanner: LibraryScanning, @unchecked Sendable {
    private let lock = NSLock()
    private var deleted = Set<String>()
    private let stepDelay: UInt64

    init(stepDelay: UInt64 = 90_000_000) {
        self.stepDelay = stepDelay
    }

    func scan(progress: @escaping @Sendable (ScanProgress) -> Void) async throws -> ScanResult {
        for stage in ScanProgress.Stage.allCases {
            for step in 0...4 {
                try Task.checkCancellation()
                progress(ScanProgress(stage: stage, completed: step, total: 4))
                try await Task.sleep(nanoseconds: stepDelay)
            }
        }
        let gone = lock.withLock { deleted }
        return Self.result.removing(gone)
    }

    func delete(_ ids: [String]) async -> DeletionOutcome {
        try? await Task.sleep(nanoseconds: 250_000_000)
        let gone = lock.withLock { () -> Set<String> in
            let fresh = Set(ids).subtracting(deleted)
            deleted.formUnion(fresh)
            return fresh
        }
        return .deleted(gone)
    }

    func existing(_ ids: Set<String>) async -> Set<String> {
        lock.withLock { ids.subtracting(deleted) }
    }

    // MARK: The fixture library

    static let result: ScanResult = {
        let base = Date(timeIntervalSince1970: 1_760_000_000)
        var counter = 0
        func asset(_ kind: String, _ seed: Int, _ variant: Int = 0, mb: Double, offset: TimeInterval, isScreenshot: Bool = false, video: Bool = false, favorite: Bool = false) -> LibraryAsset {
            counter += 1
            return LibraryAsset(
                id: "preview-\(kind)-\(seed)-\(variant)-\(counter)",
                kind: video ? .video : .photo,
                creationDate: base.addingTimeInterval(offset),
                pixelWidth: isScreenshot ? 1206 : 4032,
                pixelHeight: isScreenshot ? 2622 : 3024,
                byteSize: Int64(mb * 1_000_000),
                duration: video ? 42 : 0,
                isScreenshot: isScreenshot,
                isFavorite: favorite
            )
        }

        func group(_ prefix: String, _ assets: [LibraryAsset], keeper: Int = 0) -> AssetGroup {
            AssetGroup(id: "\(prefix)-\(assets[0].id)", assets: assets, suggestedKeeperID: assets[keeper].id)
        }

        let duplicates = (0..<4).map { index in
            let seed = 10 + index
            let copies = (0...(index % 2 == 0 ? 2 : 1)).map { _ in asset("scene", seed, mb: 3.4 + Double(index) * 0.6, offset: Double(index) * 86_400) }
            return group("dup", copies)
        }
        let similar = (0..<5).map { index in
            let seed = 30 + index
            let shots = (0..<(3 + index % 3)).map { variant in
                asset("scene", seed, variant, mb: 2.8 + Double(variant) * 0.3, offset: Double(index) * 40_000 + Double(variant) * 6, favorite: index == 1 && variant == 2)
            }
            return group("sim", shots, keeper: index == 1 ? 2 : shots.count - 1)
        }
        let bursts = (0..<2).map { index in
            let frames = (0..<5).map { variant in asset("scene", 60 + index, variant, mb: 2.2, offset: 900_000 + Double(index) * 5_000 + Double(variant) * 0.3) }
            return group("burst", frames, keeper: 2)
        }
        let screenshots = (0..<14).map { index in asset("shot", 80 + index, mb: 0.9 + Double(index % 4) * 0.4, offset: 1_200_000 + Double(index) * 7_200, isScreenshot: true) }
        let videos = [182.0, 96.4, 61.2, 18.9, 7.3].enumerated().map { index, mb in asset("video", 120 + index, mb: mb, offset: 2_000_000 + Double(index) * 90_000, video: true) }
        let blurry = (0..<3).map { index in asset("blur", 140 + index, mb: 1.6, offset: 2_500_000 + Double(index) * 3_000) }

        return ScanResult(
            duplicates: duplicates,
            similar: similar,
            bursts: bursts,
            screenshots: screenshots,
            videos: videos,
            blurry: blurry,
            skippedCount: 0,
            scannedCount: 346,
            finishedAt: base
        )
    }()
}

/// Thumbnails for preview ids, drawn from `SampleArt`.
@MainActor
final class PreviewThumbnails: ThumbnailProviding {
    private let cache = NSCache<NSString, UIImage>()

    func thumbnail(for id: String, side: CGFloat, scale: CGFloat) async -> UIImage? {
        let key = "\(id)@\(side)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let parts = id.split(separator: "-")
        guard parts.count >= 4, let seed = Int(parts[2]), let variant = Int(parts[3]) else { return nil }
        let kind: SampleArt.Kind = switch parts[1] {
        case "shot": .screenshot(seed: seed)
        case "blur": .blurred(seed: seed)
        default: .scene(seed: seed, variant: variant)
        }
        let pixels = side * scale
        let image = SampleArt.image(kind, size: CGSize(width: pixels, height: pixels * (parts[1] == "shot" ? 2.17 : 1.33)))
        cache.setObject(image, forKey: key)
        return image
    }
}

/// Writes a small, known library into the simulator so the real PhotoKit
/// scan has something to find: copies, similar runs, a few soft photos,
/// screenshots and three videos. Debug builds only.
enum LibrarySeeder {
    static func seed() async throws -> Int {
        var written = 0
        let now = Date()

        func jpeg(_ kind: SampleArt.Kind, screenshot: Bool = false) -> Data {
            let size = screenshot ? CGSize(width: 1179, height: 2556) : CGSize(width: 1800, height: 1350)
            let image = SampleArt.image(kind, size: size)
            return encode(image, markAsScreenshot: screenshot)
        }

        var plan: [(data: Data, date: Date, isVideo: Bool)] = []

        // Ordinary, unique photos across a few weeks.
        for seed in 200..<218 {
            plan.append((jpeg(.scene(seed: seed)), now.addingTimeInterval(-Double(seed - 199) * 86_400 * 1.7), false))
        }
        // Exact copies: identical bytes saved more than once.
        for seed in 300..<304 {
            let data = jpeg(.scene(seed: seed))
            let date = now.addingTimeInterval(-Double(seed - 299) * 50_000)
            for _ in 0..<(seed.isMultiple(of: 2) ? 3 : 2) {
                plan.append((data, date, false))
            }
        }
        // Similar runs: the same moment, nudged.
        for seed in 400..<405 {
            let start = now.addingTimeInterval(-Double(seed - 399) * 140_000)
            for variant in 0..<(3 + seed % 2) {
                plan.append((jpeg(.scene(seed: seed, variant: variant)), start.addingTimeInterval(Double(variant) * 4), false))
            }
        }
        // Soft photos.
        for seed in 500..<503 {
            plan.append((jpeg(.blurred(seed: seed)), now.addingTimeInterval(-Double(seed - 499) * 33_000), false))
        }
        // Screenshots.
        for seed in 600..<608 {
            plan.append((jpeg(.screenshot(seed: seed), screenshot: true), now.addingTimeInterval(-Double(seed - 599) * 20_000), false))
        }

        try await PHPhotoLibrary.shared().performChanges {
            for item in plan {
                let request = PHAssetCreationRequest.forAsset()
                request.creationDate = item.date
                request.addResource(with: .photo, data: item.data, options: nil)
            }
        }
        written += plan.count

        // Videos, written to temporary files first.
        for (index, seconds) in [6.0, 4.0, 2.0].enumerated() {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("sweep-sample-\(index).mov")
            try? FileManager.default.removeItem(at: url)
            try await writeVideo(to: url, seconds: seconds, seed: 700 + index)
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.creationDate = now.addingTimeInterval(-Double(index) * 70_000)
                let options = PHAssetResourceCreationOptions()
                options.shouldMoveFile = true
                request.addResource(with: .video, fileURL: url, options: options)
            }
            written += 1
        }
        return written
    }

    /// JPEG with an Exif user comment of "Screenshot", which is how Photos
    /// recognises screenshots it did not take itself.
    private static func encode(_ image: UIImage, markAsScreenshot: Bool) -> Data {
        guard let cg = image.cgImage else { return Data() }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else { return Data() }
        var properties: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.9]
        if markAsScreenshot {
            properties[kCGImagePropertyExifDictionary] = [kCGImagePropertyExifUserComment: "Screenshot"]
        }
        CGImageDestinationAddImage(destination, cg, properties as CFDictionary)
        CGImageDestinationFinalize(destination)
        return data as Data
    }

    private static func writeVideo(to url: URL, seconds: Double, seed: Int) async throws {
        let size = CGSize(width: 1280, height: 720)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: size.width,
            AVVideoHeightKey: size.height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 8_000_000],
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
            kCVPixelBufferWidthKey as String: size.width,
            kCVPixelBufferHeightKey as String: size.height,
        ])
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let fps: Int32 = 24
        let frames = Int(seconds * Double(fps))
        for frame in 0..<frames {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 2_000_000)
            }
            let image = SampleArt.image(.scene(seed: seed, variant: frame / 6), size: size)
            guard let pool = adaptor.pixelBufferPool, let cg = image.cgImage else { continue }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { continue }
            CVPixelBufferLockBaseAddress(buffer, [])
            if let context = CGContext(
                data: CVPixelBufferGetBaseAddress(buffer),
                width: Int(size.width),
                height: Int(size.height),
                bitsPerComponent: 8,
                bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
            ) {
                context.draw(cg, in: CGRect(origin: .zero, size: size))
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: fps))
        }
        input.markAsFinished()
        await writer.finishWriting()
        if let error = writer.error { throw error }
    }
}
#endif
