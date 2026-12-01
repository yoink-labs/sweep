import Foundation
import Photos
import UIKit

/// Scans the library and deletes from it. Replaceable in tests and previews.
protocol LibraryScanning: Sendable {
    func scan(progress: @escaping @Sendable (ScanProgress) -> Void) async throws -> ScanResult
    /// Asks iOS to delete the assets. iOS shows its own confirmation; a
    /// cancelled prompt returns `.cancelled`, never an error. `.deleted` carries
    /// only the ids that are actually gone afterwards.
    func delete(_ ids: [String]) async -> DeletionOutcome
    /// Which of these identifiers still exist in the library.
    func existing(_ ids: Set<String>) async -> Set<String>
}

enum DeletionOutcome: Equatable, Sendable {
    /// The ids that were in the library before and are not after. Can be
    /// smaller than what was asked for, or empty if everything was already
    /// gone.
    case deleted(Set<String>)
    case cancelled
    case failed(String)
}

/// The real scan: PhotoKit for the inventory and sizes, small thumbnails for
/// fingerprints. Everything runs off the main actor; nothing leaves the phone.
struct PhotoKitScanner: LibraryScanning {
    var thresholds: Grouping.Thresholds = .standard

    func scan(progress: @escaping @Sendable (ScanProgress) -> Void) async throws -> ScanResult {
        try await Task.detached(priority: .userInitiated) {
            try Self.run(thresholds: thresholds, progress: progress)
        }.value
    }

    func delete(_ ids: [String]) async -> DeletionOutcome {
        // Only ask about what still exists; a photo deleted in Photos since
        // the scan must not be counted in the receipt.
        let present = await existing(Set(ids))
        guard !present.isEmpty else { return .deleted([]) }
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: Array(present), options: nil)
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(assets)
            }
        } catch {
            let nsError = error as NSError
            // The person tapped "Don't Allow" on the system prompt.
            if nsError.domain == NSCocoaErrorDomain, nsError.code == NSUserCancelledError {
                return .cancelled
            }
            if nsError.domain == PHPhotosErrorDomain, nsError.code == PHPhotosError.userCancelled.rawValue {
                return .cancelled
            }
            return .failed(nsError.localizedDescription)
        }
        // Re-check: report exactly what left the library.
        let remaining = await existing(present)
        return .deleted(present.subtracting(remaining))
    }

    func existing(_ ids: Set<String>) async -> Set<String> {
        await Task.detached(priority: .utility) {
            let result = PHAsset.fetchAssets(withLocalIdentifiers: Array(ids), options: nil)
            var found = Set<String>()
            result.enumerateObjects { asset, _, _ in found.insert(asset.localIdentifier) }
            return found
        }.value
    }

    // MARK: The pipeline

    private static func run(
        thresholds: Grouping.Thresholds,
        progress: @Sendable (ScanProgress) -> Void
    ) throws -> ScanResult {
        progress(.starting)

        let options = PHFetchOptions()
        options.includeAllBurstAssets = true
        options.includeHiddenAssets = false
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let fetch = PHAsset.fetchAssets(with: options)
        let total = fetch.count
        progress(ScanProgress(stage: .reading, completed: total, total: total))

        // 1. Inventory and sizes.
        var assets: [LibraryAsset] = []
        var handles: [String: PHAsset] = [:]
        assets.reserveCapacity(total)
        for index in 0..<total {
            if index.isMultiple(of: 64) {
                try Task.checkCancellation()
                progress(ScanProgress(stage: .measuring, completed: index, total: total))
            }
            let asset = fetch.object(at: index)
            guard asset.mediaType == .image || asset.mediaType == .video else { continue }
            handles[asset.localIdentifier] = asset
            assets.append(describe(asset))
        }

        // 2. Fingerprints for photos, from 128 px thumbnails, local only.
        let photos = assets.filter { $0.kind == .photo }
        let manager = PHImageManager.default()
        let request = PHImageRequestOptions()
        request.isSynchronous = true
        request.deliveryMode = .highQualityFormat
        request.resizeMode = .fast
        request.isNetworkAccessAllowed = false
        request.version = .current

        var measured: [Grouping.Measured] = []
        measured.reserveCapacity(photos.count)
        var skipped = 0
        let side = CGFloat(ImageFingerprint.sharpnessSide * 2)

        for (index, photo) in photos.enumerated() {
            if index.isMultiple(of: 16) {
                try Task.checkCancellation()
                progress(ScanProgress(stage: .comparing, completed: index, total: photos.count))
            }
            guard let handle = handles[photo.id] else { continue }
            var cgImage: CGImage?
            autoreleasepool {
                manager.requestImage(
                    for: handle,
                    targetSize: CGSize(width: side, height: side),
                    contentMode: .aspectFill,
                    options: request
                ) { image, _ in
                    cgImage = image?.cgImage
                }
            }
            guard let cgImage, let print = ImageFingerprint(image: cgImage) else {
                skipped += 1
                continue
            }
            measured.append((photo, print))
        }

        // 3. Grouping.
        try Task.checkCancellation()
        progress(ScanProgress(stage: .grouping, completed: 0, total: 1))

        let sharpness = Dictionary(measured.map { ($0.asset.id, $0.print.sharpness) }, uniquingKeysWith: { a, _ in a })
        let duplicates = Grouping.duplicates(measured, thresholds: thresholds)
        let inDuplicates = Set(duplicates.flatMap { $0.assets.map(\.id) })
        let similar = Grouping.similar(measured, excluding: inDuplicates, thresholds: thresholds)
        let bursts = Grouping.bursts(photos, sharpness: sharpness)
        let blurry = Grouping.blurry(measured, thresholds: thresholds)

        progress(ScanProgress(stage: .grouping, completed: 1, total: 1))

        return ScanResult(
            duplicates: duplicates,
            similar: similar,
            bursts: bursts,
            screenshots: photos.filter(\.isScreenshot).sorted { ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast) },
            videos: assets.filter { $0.kind == .video }.sorted { ($0.byteSize ?? 0) > ($1.byteSize ?? 0) },
            blurry: blurry,
            skippedCount: skipped,
            scannedCount: assets.count,
            finishedAt: .now
        )
    }

    private static func describe(_ asset: PHAsset) -> LibraryAsset {
        let resources = PHAssetResource.assetResources(for: asset)
        // PhotoKit does not publish a size API; `fileSize` is the value every
        // on-device cleaner reads. When it is missing we say "unknown".
        let sizes = resources.compactMap { ($0.value(forKey: "fileSize") as? NSNumber)?.int64Value }
        let isEdited = resources.contains { $0.type == .adjustmentData || $0.type == .fullSizePhoto || $0.type == .fullSizeVideo }

        return LibraryAsset(
            id: asset.localIdentifier,
            kind: asset.mediaType == .video ? .video : .photo,
            creationDate: asset.creationDate,
            pixelWidth: asset.pixelWidth,
            pixelHeight: asset.pixelHeight,
            byteSize: sizes.isEmpty ? nil : sizes.reduce(0, +),
            duration: asset.duration,
            isScreenshot: asset.mediaSubtypes.contains(.photoScreenshot),
            isFavorite: asset.isFavorite,
            isEdited: isEdited,
            burstIdentifier: asset.representsBurst || asset.burstIdentifier != nil ? asset.burstIdentifier : nil,
            isBurstPick: asset.burstSelectionTypes.contains(.userPick) || asset.burstSelectionTypes.contains(.autoPick)
        )
    }
}

// MARK: Thumbnails

/// Supplies thumbnails to the review screens. Replaceable for previews.
@MainActor
protocol ThumbnailProviding: AnyObject {
    func thumbnail(for id: String, side: CGFloat, scale: CGFloat) async -> UIImage?
}

@MainActor
final class PhotoKitThumbnails: ThumbnailProviding {
    private let manager = PHCachingImageManager()
    private let cache = NSCache<NSString, UIImage>()

    init() {
        cache.countLimit = 600
    }

    func thumbnail(for id: String, side: CGFloat, scale: CGFloat) async -> UIImage? {
        let pixels = (side * scale).rounded()
        let key = "\(id)@\(pixels)" as NSString
        if let cached = cache.object(forKey: key) { return cached }

        guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject else {
            return nil
        }
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true

        let image: UIImage? = await withCheckedContinuation { continuation in
            var resumed = false
            manager.requestImage(
                for: asset,
                targetSize: CGSize(width: pixels, height: pixels),
                contentMode: .aspectFill,
                options: options
            ) { image, info in
                let degraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                guard !resumed, !degraded || image == nil else { return }
                resumed = true
                continuation.resume(returning: image)
            }
        }
        if let image { cache.setObject(image, forKey: key) }
        return image
    }
}
