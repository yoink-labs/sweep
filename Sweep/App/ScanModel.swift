import Foundation
import Observation

/// What happened the last time Sweep deleted something. Measured from the
/// assets that were removed, never estimated.
struct CleanupReceipt: Equatable, Sendable, Identifiable {
    var id: Date { date }
    var count: Int
    var bytes: Int64
    var hasUnknownSizes: Bool
    var date: Date
}

/// The scan, the person's choices, and deletion. Survives folds, rotations
/// and tab switches because it lives in the app model, not in a view.
@Observable
@MainActor
final class ScanModel {
    enum Phase: Equatable {
        case idle
        case scanning(ScanProgress)
        case ready
        case failed(String)
    }

    private(set) var phase: Phase = .idle
    private(set) var result: ScanResult?
    /// Asset ids marked to delete. Global, so an asset that is both a
    /// screenshot and blurry has one answer.
    private(set) var selection: Set<String> = []
    private var keeperOverrides: [String: String] = [:]
    private(set) var isDeleting = false
    private(set) var lastReceipt: CleanupReceipt?
    private(set) var lastDeletionMessage: String?

    let scanner: LibraryScanning
    private var task: Task<Void, Never>?

    init(scanner: LibraryScanning) {
        self.scanner = scanner
    }

    // MARK: State

    var isScanning: Bool {
        if case .scanning = phase { return true }
        return false
    }

    var progress: ScanProgress? {
        if case let .scanning(progress) = phase { return progress }
        return nil
    }

    var hasResult: Bool { result != nil }

    // MARK: Scanning

    func start() {
        guard !isScanning else { return }
        task?.cancel()
        phase = .scanning(.starting)
        lastDeletionMessage = nil
        let scanner = scanner
        let report: @Sendable (ScanProgress) -> Void = { progress in
            Task { @MainActor in self.receive(progress) }
        }
        task = Task {
            do {
                let result = try await scanner.scan(progress: report)
                guard !Task.isCancelled else { return }
                self.apply(result)
            } catch is CancellationError {
                self.phase = self.result == nil ? .idle : .ready
            } catch {
                self.phase = .failed(error.localizedDescription)
            }
        }
    }

    private func receive(_ progress: ScanProgress) {
        guard isScanning else { return }
        // Never move backwards if updates arrive out of order.
        if let current = self.progress, current.fraction > progress.fraction { return }
        phase = .scanning(progress)
    }

    func cancel() {
        task?.cancel()
        task = nil
        phase = result == nil ? .idle : .ready
    }

    func reset() {
        cancel()
        result = nil
        selection = []
        keeperOverrides = [:]
        phase = .idle
    }

    func apply(_ result: ScanResult) {
        self.result = result
        keeperOverrides = [:]
        selection = []
        for category in CleanupCategory.scanned where category.preselectsCandidates {
            selection.formUnion(result.candidates(for: category).map(\.id))
        }
        phase = .ready
    }

    // MARK: Keepers

    func keeperID(for group: AssetGroup) -> String {
        keeperOverrides[group.id] ?? group.suggestedKeeperID
    }

    func setKeeper(_ assetID: String, in group: AssetGroup) {
        let previous = keeperID(for: group)
        guard previous != assetID else { return }
        keeperOverrides[group.id] = assetID
        // The new keeper can't also be going; the old keeper takes its place
        // in the selection only if the rest of the group was already going.
        let wasRestSelected = group.assets.filter { $0.id != previous }.allSatisfy { selection.contains($0.id) }
        selection.remove(assetID)
        if wasRestSelected { selection.insert(previous) }
    }

    // MARK: Candidates

    func candidates(for category: CleanupCategory) -> [LibraryAsset] {
        guard let result else { return [] }
        guard category.isGrouped else { return result.items(for: category) }
        return result.groups(for: category).flatMap { group in
            let keeper = keeperID(for: group)
            return group.assets.filter { $0.id != keeper }
        }
    }

    func candidateBytes(for category: CleanupCategory) -> Int64 {
        candidates(for: category).reduce(0) { $0 + ($1.byteSize ?? 0) }
    }

    // MARK: Selection

    func isSelected(_ id: String) -> Bool { selection.contains(id) }

    func toggle(_ asset: LibraryAsset, in group: AssetGroup? = nil) {
        if selection.contains(asset.id) {
            selection.remove(asset.id)
            return
        }
        // Selecting the last copy of a group would leave nothing. Make the
        // next best one the keeper instead of deleting the whole moment.
        if let group, keeperID(for: group) == asset.id {
            let others = group.assets.filter { $0.id != asset.id }
            if let replacement = BestPick.keeper(in: others) {
                keeperOverrides[group.id] = replacement.id
                selection.remove(replacement.id)
            }
        }
        selection.insert(asset.id)
    }

    func selected(in category: CleanupCategory) -> [LibraryAsset] {
        guard let result else { return [] }
        return result.items(for: category).filter { selection.contains($0.id) }.uniqued()
    }

    func selectedBytes(in category: CleanupCategory) -> Int64 {
        selected(in: category).reduce(0) { $0 + ($1.byteSize ?? 0) }
    }

    func selectSuggested(in category: CleanupCategory) {
        selection.formUnion(candidates(for: category).map(\.id))
    }

    func clearSelection(in category: CleanupCategory) {
        guard let result else { return }
        selection.subtract(result.items(for: category).map(\.id))
    }

    func allSuggestedSelected(in category: CleanupCategory) -> Bool {
        let ids = candidates(for: category).map(\.id)
        return !ids.isEmpty && ids.allSatisfy(selection.contains)
    }

    // MARK: Deleting

    /// Deletes through PhotoKit. iOS shows its own confirmation; a cancelled
    /// prompt changes nothing.
    @discardableResult
    func delete(_ assets: [LibraryAsset]) async -> DeletionOutcome {
        let unique = assets.uniqued()
        guard !unique.isEmpty, !isDeleting else { return .cancelled }
        isDeleting = true
        defer { isDeleting = false }

        let outcome = await scanner.delete(unique.map(\.id))
        switch outcome {
        case .deleted:
            let ids = Set(unique.map(\.id))
            lastReceipt = CleanupReceipt(
                count: unique.count,
                bytes: unique.reduce(0) { $0 + ($1.byteSize ?? 0) },
                hasUnknownSizes: unique.contains { $0.byteSize == nil },
                date: .now
            )
            lastDeletionMessage = nil
            remove(ids)
        case .cancelled:
            lastDeletionMessage = "Nothing was deleted."
        case let .failed(message):
            lastDeletionMessage = "iOS could not delete these: \(message)"
        }
        return outcome
    }

    func dismissReceipt() {
        lastReceipt = nil
    }

    /// Called when the library changes outside Sweep: drops anything that
    /// was deleted in Photos so the review never shows a ghost.
    func reconcileWithLibrary() async {
        guard let result, !isDeleting else { return }
        let ids = result.allAssetIDs
        guard !ids.isEmpty else { return }
        let existing = await scanner.existing(ids)
        let missing = ids.subtracting(existing)
        remove(missing)
    }

    private func remove(_ ids: Set<String>) {
        guard !ids.isEmpty, let current = result else { return }
        result = current.removing(ids)
        selection.subtract(ids)
        keeperOverrides = keeperOverrides.filter { !ids.contains($0.value) }
    }
}

extension Array where Element == LibraryAsset {
    func uniqued() -> [LibraryAsset] {
        var seen = Set<String>()
        return filter { seen.insert($0.id).inserted }
    }
}
