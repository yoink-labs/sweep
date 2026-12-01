import Foundation
@testable import Sweep

@MainActor
final class FakePhotoLibrary: PhotoLibraryProviding {
    var access: PhotoAccessState
    var summaryValue: LibrarySummary
    var onLibraryChange: (@MainActor () -> Void)?
    var requestResult: PhotoAccessState?
    private(set) var didPresentLimitedPicker = false
    private(set) var didOpenSettings = false
    private(set) var requestCount = 0

    init(access: PhotoAccessState = .authorized, summary: LibrarySummary? = nil) {
        self.access = access
        self.summaryValue = summary ?? LibrarySummary(
            photoCount: 10,
            videoCount: 2,
            screenshotCount: 3,
            access: access,
            capturedAt: .now
        )
    }

    func requestAccess() async -> PhotoAccessState {
        requestCount += 1
        if let requestResult {
            access = requestResult
            summaryValue.access = requestResult
        }
        return access
    }

    func summary() async -> LibrarySummary {
        summaryValue
    }

    /// Simulates PhotoKit's change notification so the refresh path can be
    /// tested without a real library.
    func simulateLibraryChange() {
        onLibraryChange?()
    }

    func presentLimitedPicker() {
        didPresentLimitedPicker = true
    }

    func openSettings() {
        didOpenSettings = true
    }
}

@MainActor
final class FakeStorage: DeviceStorageProviding {
    var value: StorageSnapshot

    init(value: StorageSnapshot = StorageSnapshot(
        totalBytes: 100_000,
        availableBytes: 25_000,
        capturedAt: .now,
        isAvailable: true
    )) {
        self.value = value
    }

    func snapshot() -> StorageSnapshot {
        value
    }
}

@MainActor
final class FakePurchases: PurchasesService {
    var supportsTips = false
    var products: [SupporterProduct] = []
    var outcome: PurchaseOutcome = .unavailable

    func loadSupporterProducts() async -> [SupporterProduct] {
        products
    }

    func purchase(productID: String) async -> PurchaseOutcome {
        outcome
    }
}
