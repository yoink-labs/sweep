import Foundation

/// The decisions a scan makes, as pure functions over already-measured
/// assets. No PhotoKit here, so every rule is unit-tested.
enum Grouping {
    struct Thresholds: Sendable {
        /// Hamming distance at or under which two same-size photos are copies.
        var duplicateDistance = 2
        /// Hamming distance at or under which two photos taken close together
        /// count as the same moment.
        var similarDistance = 12
        /// How far apart in time two shots can be and still be "the same
        /// moment".
        var similarWindow: TimeInterval = 120
        /// Below this sharpness a photo is offered as possibly blurry.
        var blurSharpness: Double = 60

        static let standard = Thresholds()
    }

    typealias Measured = (asset: LibraryAsset, print: ImageFingerprint)

    /// Exact and near-exact copies: same pixel size, (almost) the same hash.
    /// Flat frames are left out because every black photo hashes alike.
    static func duplicates(_ items: [Measured], thresholds: Thresholds = .standard) -> [AssetGroup] {
        let candidates = items.filter { !$0.print.isFlat }
        var buckets: [String: [Measured]] = [:]
        for item in candidates {
            buckets["\(item.asset.pixelWidth)x\(item.asset.pixelHeight)", default: []].append(item)
        }

        var groups: [AssetGroup] = []
        for bucket in buckets.values where bucket.count > 1 {
            let sorted = bucket.sorted { $0.print.hash < $1.print.hash }
            let sets = cluster(sorted) { a, b in
                isCopy(a, b, thresholds: thresholds)
            }
            groups += sets.map { makeGroup(prefix: "dup", $0) }
        }
        return groups.sorted { $0.extraBytes > $1.extraBytes }
    }

    /// Shots of the same moment: taken within the time window, visually close.
    ///
    /// TODO(M1.5): confirm candidate pairs with Vision
    /// (`VNGenerateImageFeaturePrintRequest`, distance on the feature prints)
    /// so a 64-bit dHash is not the only judge of "same moment". Compute
    /// prints only for photos that already have a time-window neighbour, and
    /// keep dHash as the fallback when Vision fails. Tracked in docs/PLAN.md.
    /// Assets already in a duplicate group, screenshots and burst frames are
    /// left to their own categories.
    static func similar(
        _ items: [Measured],
        excluding excluded: Set<String>,
        thresholds: Thresholds = .standard
    ) -> [AssetGroup] {
        let candidates: [Measured] = items
            .filter { item in isSimilarCandidate(item, excluded: excluded) }
            .sorted { lhs, rhs in lhs.asset.creationDate! < rhs.asset.creationDate! }

        guard candidates.count > 1 else { return [] }

        var parent = Array(candidates.indices)
        func find(_ i: Int) -> Int {
            var i = i
            while parent[i] != i {
                parent[i] = parent[parent[i]]
                i = parent[i]
            }
            return i
        }

        for i in candidates.indices {
            var j = i + 1
            while j < candidates.count,
                  candidates[j].asset.creationDate!.timeIntervalSince(candidates[i].asset.creationDate!) <= thresholds.similarWindow {
                if ImageFingerprint.distance(candidates[i].print.hash, candidates[j].print.hash) <= thresholds.similarDistance {
                    let a = find(i), b = find(j)
                    if a != b { parent[b] = a }
                }
                j += 1
            }
        }

        var sets: [Int: [Measured]] = [:]
        for i in candidates.indices {
            sets[find(i), default: []].append(candidates[i])
        }
        let groups: [AssetGroup] = sets.values
            .filter { $0.count > 1 }
            .map { makeGroup(prefix: "sim", $0) }
        return groups.sorted { lhs, rhs in
            let left: Date = lhs.assets.first?.creationDate ?? .distantPast
            let right: Date = rhs.assets.first?.creationDate ?? .distantPast
            return left > right
        }
    }

    /// Two photos are copies only if they look the same *and* the files
    /// agree: identical byte size, or (when PhotoKit gives no size) the same
    /// capture time. Look-alikes that differ in either are "similar", which
    /// is never preselected.
    static func isCopy(_ a: Measured, _ b: Measured, thresholds: Thresholds = .standard) -> Bool {
        guard ImageFingerprint.distance(a.print.hash, b.print.hash) <= thresholds.duplicateDistance else { return false }
        if let left = a.asset.byteSize, let right = b.asset.byteSize {
            return left == right
        }
        guard let left = a.asset.creationDate, let right = b.asset.creationDate else { return false }
        return abs(left.timeIntervalSince(right)) < 1
    }

    private static func isSimilarCandidate(_ item: Measured, excluded: Set<String>) -> Bool {
        if excluded.contains(item.asset.id) { return false }
        if item.asset.isScreenshot { return false }
        if item.asset.burstIdentifier != nil { return false }
        if item.print.isFlat { return false }
        return item.asset.creationDate != nil
    }

    /// Bursts with more than one frame. The keeper is the frame the person or
    /// the camera picked; otherwise the sharpest.
    static func bursts(_ assets: [LibraryAsset], sharpness: [String: Double] = [:]) -> [AssetGroup] {
        let byBurst = Dictionary(grouping: assets.filter { $0.burstIdentifier != nil }, by: { $0.burstIdentifier! })
        return byBurst.compactMap { identifier, frames in
            guard frames.count > 1 else { return nil }
            let sorted = frames.sorted { ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast) }
            let keeper = sorted.first(where: \.isBurstPick)
                ?? BestPick.keeper(in: sorted, sharpness: sharpness)
                ?? sorted[0]
            return AssetGroup(id: "burst-\(identifier)", assets: sorted, suggestedKeeperID: keeper.id)
        }
        .sorted { $0.extraBytes > $1.extraBytes }
    }

    static func blurry(_ items: [Measured], thresholds: Thresholds = .standard) -> [LibraryAsset] {
        items
            .filter { !$0.asset.isScreenshot && !$0.print.isFlat && $0.print.sharpness < thresholds.blurSharpness }
            .sorted { $0.print.sharpness < $1.print.sharpness }
            .map(\.asset)
    }

    // MARK: Helpers

    /// Single-link clustering of a list sorted so that matches sit close
    /// together; falls back to a full pass for small buckets.
    private static func cluster(_ items: [Measured], matches: (Measured, Measured) -> Bool) -> [[Measured]] {
        var parent = Array(items.indices)
        func find(_ i: Int) -> Int {
            var i = i
            while parent[i] != i {
                parent[i] = parent[parent[i]]
                i = parent[i]
            }
            return i
        }

        let fullPass = items.count <= 400
        for i in items.indices {
            let upper = fullPass ? items.count : min(items.count, i + 24)
            for j in (i + 1)..<max(i + 1, upper) where matches(items[i], items[j]) {
                let a = find(i), b = find(j)
                if a != b { parent[b] = a }
            }
        }

        var sets: [Int: [Measured]] = [:]
        for i in items.indices {
            sets[find(i), default: []].append(items[i])
        }
        return sets.values.filter { $0.count > 1 }
    }

    private static func makeGroup(prefix: String, _ members: [Measured]) -> AssetGroup {
        let sharpness = Dictionary(uniqueKeysWithValues: members.map { ($0.asset.id, $0.print.sharpness) })
        let assets = members.map(\.asset).sorted { ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast) }
        let keeper = BestPick.keeper(in: assets, sharpness: sharpness) ?? assets[0]
        let id = "\(prefix)-" + assets.map(\.id).sorted().joined(separator: "|")
        return AssetGroup(id: id, assets: assets, suggestedKeeperID: keeper.id)
    }
}

/// Picks the photo to keep from a group. In order: a favourite, an edited
/// photo, the sharpest, the largest, then the earliest.
enum BestPick {
    static func keeper(in assets: [LibraryAsset], sharpness: [String: Double] = [:]) -> LibraryAsset? {
        assets.max { lhs, rhs in
            score(lhs, sharpness[lhs.id]).lexicographicallyPrecedes(score(rhs, sharpness[rhs.id]))
        }
    }

    private static func score(_ asset: LibraryAsset, _ sharpness: Double?) -> [Double] {
        [
            asset.isFavorite ? 1 : 0,
            asset.isEdited ? 1 : 0,
            // Bucketed so tiny measurement noise does not beat resolution.
            ((sharpness ?? 0) / 10).rounded(.down),
            Double(asset.pixelCount),
            Double(asset.byteSize ?? 0),
            -(asset.creationDate?.timeIntervalSince1970 ?? 0),
        ]
    }
}
