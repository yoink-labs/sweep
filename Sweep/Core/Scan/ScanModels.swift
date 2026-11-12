import Foundation

/// One photo or video, described by what the scan needs and nothing else.
/// Built off the main actor from PhotoKit, so it holds the local identifier,
/// never a `PHAsset`.
struct LibraryAsset: Identifiable, Hashable, Sendable {
    enum Kind: String, Sendable {
        case photo
        case video
    }

    let id: String
    var kind: Kind
    var creationDate: Date?
    var pixelWidth: Int
    var pixelHeight: Int
    /// Sum of every resource PhotoKit stores for the asset (a Live Photo's
    /// paired video included). `nil` when PhotoKit does not report a size.
    var byteSize: Int64?
    var duration: TimeInterval = 0
    var isScreenshot = false
    var isFavorite = false
    var isEdited = false
    var burstIdentifier: String?
    var isBurstPick = false

    var pixelCount: Int { pixelWidth * pixelHeight }
}

/// A set of assets that are copies or near-copies of each other, with the one
/// Sweep suggests keeping.
struct AssetGroup: Identifiable, Hashable, Sendable {
    let id: String
    var assets: [LibraryAsset]
    var suggestedKeeperID: String

    /// Bytes that leave if everything but the keeper goes.
    var extraBytes: Int64 {
        assets.filter { $0.id != suggestedKeeperID }.reduce(0) { $0 + ($1.byteSize ?? 0) }
    }
}

/// What a scan found. Every number here is measured from the library.
struct ScanResult: Equatable, Sendable {
    var duplicates: [AssetGroup] = []
    var similar: [AssetGroup] = []
    var bursts: [AssetGroup] = []
    var screenshots: [LibraryAsset] = []
    var videos: [LibraryAsset] = []
    var blurry: [LibraryAsset] = []

    /// Photos the scan could not compare, usually because they live only in
    /// iCloud. Reported, never hidden.
    var skippedCount = 0
    var scannedCount = 0
    var finishedAt: Date = .now

    static let empty = ScanResult()

    func groups(for category: CleanupCategory) -> [AssetGroup] {
        switch category {
        case .duplicates: duplicates
        case .similar: similar
        case .bursts: bursts
        default: []
        }
    }

    func items(for category: CleanupCategory) -> [LibraryAsset] {
        switch category {
        case .screenshots: screenshots
        case .videos: videos
        case .blurry: blurry
        case .duplicates, .similar, .bursts: groups(for: category).flatMap(\.assets)
        case .contacts: []
        }
    }

    /// Items a person could remove in this category: everything but the
    /// keepers for grouped categories, every item for flat ones.
    func candidates(for category: CleanupCategory) -> [LibraryAsset] {
        if category.isGrouped {
            return groups(for: category).flatMap { group in
                group.assets.filter { $0.id != group.suggestedKeeperID }
            }
        }
        return items(for: category)
    }

    func candidateBytes(for category: CleanupCategory) -> Int64 {
        candidates(for: category).reduce(0) { $0 + ($1.byteSize ?? 0) }
    }

    /// Unique candidate bytes across categories (an asset can be both a
    /// screenshot and blurry; it only leaves once).
    var totalCandidateBytes: Int64 {
        var seen = Set<String>()
        var total: Int64 = 0
        for category in CleanupCategory.scanned {
            for asset in candidates(for: category) where seen.insert(asset.id).inserted {
                total += asset.byteSize ?? 0
            }
        }
        return total
    }

    var totalCandidateCount: Int {
        Set(CleanupCategory.scanned.flatMap { candidates(for: $0).map(\.id) }).count
    }

    var isEmpty: Bool {
        CleanupCategory.scanned.allSatisfy { items(for: $0).isEmpty }
    }

    /// Drops assets that no longer exist (deleted here or in Photos) and any
    /// group left with a single member.
    func removing(_ ids: Set<String>) -> ScanResult {
        guard !ids.isEmpty else { return self }
        var copy = self
        func prune(_ groups: [AssetGroup]) -> [AssetGroup] {
            groups.compactMap { group in
                var group = group
                group.assets.removeAll { ids.contains($0.id) }
                guard group.assets.count > 1 else { return nil }
                if !group.assets.contains(where: { $0.id == group.suggestedKeeperID }) {
                    group.suggestedKeeperID = BestPick.keeper(in: group.assets)?.id ?? group.assets[0].id
                }
                return group
            }
        }
        copy.duplicates = prune(duplicates)
        copy.similar = prune(similar)
        copy.bursts = prune(bursts)
        copy.screenshots.removeAll { ids.contains($0.id) }
        copy.videos.removeAll { ids.contains($0.id) }
        copy.blurry.removeAll { ids.contains($0.id) }
        return copy
    }

    var allAssetIDs: Set<String> {
        Set(CleanupCategory.scanned.flatMap { items(for: $0).map(\.id) })
    }
}

/// Where a running scan is, for the progress UI.
struct ScanProgress: Equatable, Sendable {
    enum Stage: Int, Sendable, CaseIterable {
        case reading
        case measuring
        case comparing
        case grouping

        var title: String {
            switch self {
            case .reading: "Reading the library"
            case .measuring: "Measuring files"
            case .comparing: "Comparing photos"
            case .grouping: "Grouping matches"
            }
        }
    }

    var stage: Stage
    var completed: Int
    var total: Int

    /// Overall fraction, weighting comparing (the slow part) most.
    var fraction: Double {
        let weights: [Stage: (start: Double, span: Double)] = [
            .reading: (0, 0.05),
            .measuring: (0.05, 0.20),
            .comparing: (0.25, 0.70),
            .grouping: (0.95, 0.05),
        ]
        let weight = weights[stage] ?? (0, 1)
        let local = total > 0 ? min(1, Double(completed) / Double(total)) : 0
        return min(1, weight.start + weight.span * local)
    }

    static let starting = ScanProgress(stage: .reading, completed: 0, total: 0)
}

extension CleanupCategory {
    /// The categories a photo-library scan fills, in display order.
    static let scanned: [CleanupCategory] = [.duplicates, .similar, .bursts, .screenshots, .videos, .blurry]

    var isGrouped: Bool {
        self == .duplicates || self == .similar || self == .bursts
    }

    /// Whether the scan preselects candidates for deletion. Only exact copies
    /// and the unpicked frames of a burst; everything else waits for a person.
    var preselectsCandidates: Bool {
        self == .duplicates || self == .bursts
    }
}
