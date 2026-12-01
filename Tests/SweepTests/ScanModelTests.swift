import Foundation
import Testing
@testable import Sweep

final class FakeScanner: LibraryScanning, @unchecked Sendable {
    var result: ScanResult
    /// nil means "behave like PhotoKit": delete what exists.
    var forcedOutcome: DeletionOutcome?
    private(set) var deletedIDs: [String] = []
    private(set) var requestedIDs: [String] = []
    var missing: Set<String> = []

    init(result: ScanResult) { self.result = result }

    func scan(progress: @escaping @Sendable (ScanProgress) -> Void) async throws -> ScanResult {
        progress(ScanProgress(stage: .comparing, completed: 1, total: 2))
        return result
    }

    func delete(_ ids: [String]) async -> DeletionOutcome {
        requestedIDs += ids
        if let forcedOutcome { return forcedOutcome }
        let gone = Set(ids).subtracting(missing)
        deletedIDs += gone
        return .deleted(gone)
    }

    func existing(_ ids: Set<String>) async -> Set<String> { ids.subtracting(missing) }
}

@MainActor
struct ScanModelTests {
    private func asset(_ id: String, mb: Int64 = 1) -> LibraryAsset {
        LibraryAsset(id: id, kind: .photo, creationDate: .now, pixelWidth: 10, pixelHeight: 10, byteSize: mb * 1_000_000)
    }

    private func fixture() -> ScanResult {
        ScanResult(
            duplicates: [AssetGroup(id: "d", assets: [asset("d1"), asset("d2"), asset("d3")], suggestedKeeperID: "d1")],
            similar: [AssetGroup(id: "s", assets: [asset("s1"), asset("s2")], suggestedKeeperID: "s2")],
            screenshots: [asset("shot", mb: 2)],
            scannedCount: 6
        )
    }

    @Test func applyPreselectsOnlyCopies() {
        let model = ScanModel(scanner: FakeScanner(result: fixture()))
        model.apply(fixture())
        #expect(model.selection == ["d2", "d3"])
        #expect(model.selected(in: .similar).isEmpty)
        #expect(model.selected(in: .screenshots).isEmpty)
    }

    @Test func choosingANewKeeperSwapsTheMarks() {
        let model = ScanModel(scanner: FakeScanner(result: fixture()))
        model.apply(fixture())
        let group = model.result!.duplicates[0]
        model.setKeeper("d3", in: group)
        #expect(model.keeperID(for: group) == "d3")
        #expect(model.selection == ["d1", "d2"])
    }

    @Test func markingTheKeeperNeverEmptiesTheGroup() {
        let model = ScanModel(scanner: FakeScanner(result: fixture()))
        model.apply(fixture())
        let group = model.result!.similar[0]
        model.toggle(group.assets[1], in: group) // s2 is the keeper
        #expect(model.isSelected("s2"))
        #expect(model.keeperID(for: group) == "s1")
        #expect(!model.isSelected("s1"))
    }

    @Test func deletingRecordsTheMeasuredBytesAndPrunes() async {
        let scanner = FakeScanner(result: fixture())
        let model = ScanModel(scanner: scanner)
        model.apply(fixture())
        let outcome = await model.delete(model.selected(in: .duplicates))
        #expect(outcome == .deleted(["d2", "d3"]))
        #expect(model.lastReceipt?.count == 2)
        #expect(model.lastReceipt?.bytes == 2_000_000)
        #expect(model.result?.duplicates.isEmpty == true)
        #expect(model.selection.isEmpty)
    }

    @Test func cancelledPromptChangesNothing() async {
        let scanner = FakeScanner(result: fixture())
        scanner.forcedOutcome = .cancelled
        let model = ScanModel(scanner: scanner)
        model.apply(fixture())
        await model.delete(model.selected(in: .duplicates))
        #expect(model.lastReceipt == nil)
        #expect(model.result?.duplicates.count == 1)
        #expect(model.lastDeletionMessage == "Nothing was deleted.")
        #expect(model.selection == ["d2", "d3"], "a cancelled prompt leaves the marks alone")
    }

    @Test func receiptCountsOnlyWhatActuallyLeft() async {
        let scanner = FakeScanner(result: fixture())
        scanner.missing = ["d3"] // deleted in Photos after the scan
        let model = ScanModel(scanner: scanner)
        model.apply(fixture())
        await model.delete(model.selected(in: .duplicates))
        #expect(model.lastReceipt?.count == 1)
        #expect(model.lastReceipt?.bytes == 1_000_000)
        #expect(model.result?.duplicates.isEmpty == true, "the vanished copy is pruned too")
    }

    @Test func nothingLeftMeansNoCompletion() async {
        let scanner = FakeScanner(result: fixture())
        scanner.missing = ["d2", "d3"]
        let model = ScanModel(scanner: scanner)
        model.apply(fixture())
        await model.delete(model.selected(in: .duplicates))
        #expect(model.lastReceipt == nil)
        #expect(model.lastDeletionMessage == "Those items were already gone from your library.")
        #expect(model.selection.isEmpty)
    }

    @Test func aBatchNeverTakesTheLastCopyOfAGroup() async {
        // s1/s2 are a similar pair; both are also screenshots, and "select
        // all" in Screenshots marks them both.
        var s1 = asset("s1"), s2 = asset("s2")
        s1.isScreenshot = true
        s2.isScreenshot = true
        let result = ScanResult(
            similar: [AssetGroup(id: "s", assets: [s1, s2], suggestedKeeperID: "s2")],
            screenshots: [s1, s2]
        )
        let scanner = FakeScanner(result: result)
        let model = ScanModel(scanner: scanner)
        model.apply(result)
        model.selectSuggested(in: .screenshots)
        #expect(model.protectedKeepers(in: model.selected(in: .screenshots)) == ["s2"])

        await model.delete(model.selected(in: .screenshots))
        #expect(scanner.requestedIDs == ["s1"], "the keeper is never sent to iOS")
        #expect(model.lastReceipt?.count == 1)
        #expect(model.lastReceipt?.keptCount == 1)
    }

    @Test func aGroupWithOnlySomeMembersMarkedIsUntouched() {
        let model = ScanModel(scanner: FakeScanner(result: fixture()))
        model.apply(fixture())
        #expect(model.protectedKeepers(in: model.selected(in: .duplicates)).isEmpty)
    }

    @Test func itemsDeletedInPhotosDisappear() async {
        let scanner = FakeScanner(result: fixture())
        scanner.missing = ["shot", "d2"]
        let model = ScanModel(scanner: scanner)
        model.apply(fixture())
        await model.reconcileWithLibrary()
        #expect(model.result?.screenshots.isEmpty == true)
        #expect(!model.isSelected("d2"))
        #expect(model.result?.duplicates.first?.assets.count == 2)
    }

    @Test func aScanRunsToReady() async throws {
        let model = ScanModel(scanner: FakeScanner(result: fixture()))
        model.start()
        for _ in 0..<50 where model.phase != .ready {
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        #expect(model.phase == .ready)
        #expect(model.result?.scannedCount == 6)
    }

    @Test func candidateBytesFollowTheKeeper() {
        let model = ScanModel(scanner: FakeScanner(result: fixture()))
        model.apply(fixture())
        #expect(model.candidateBytes(for: .duplicates) == 2_000_000)
        #expect(fixture().totalCandidateBytes == 2_000_000 + 1_000_000 + 2_000_000)
    }
}
