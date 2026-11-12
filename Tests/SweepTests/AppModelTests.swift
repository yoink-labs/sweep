import Foundation
import Testing
@testable import Sweep

@MainActor
@Suite struct AppModelTests {
    private func makeModel(
        access: PhotoAccessState = .authorized,
        onboardingOverride: Bool? = nil
    ) -> (AppModel, FakePhotoLibrary, FakeStorage, UserDefaults, String) {
        let suite = "sweep.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let photos = FakePhotoLibrary(access: access)
        let storage = FakeStorage()
        let model = AppModel(
            photos: photos,
            storage: storage,
            purchases: FakePurchases(),
            defaults: defaults,
            onboardingOverride: onboardingOverride
        )
        return (model, photos, storage, defaults, suite)
    }

    @Test func refreshReadsDeviceAndLibrary() {
        let (model, _, _, defaults, suite) = makeModel()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(!model.storage.isAvailable)
        model.refresh()

        #expect(model.storage.isAvailable)
        #expect(model.storage.freeBytes == 25_000)
        #expect(model.library.photoCount == 10)
        #expect(model.canReadLibrary)
        #expect(model.lastRefreshed != nil)
    }

    @Test func requestingAccessUpdatesTheState() async {
        let (model, photos, _, defaults, suite) = makeModel(access: .notDetermined)
        defer { defaults.removePersistentDomain(forName: suite) }

        photos.requestResult = .authorized
        await model.requestPhotoAccess()

        #expect(photos.requestCount == 1)
        #expect(model.library.access == .authorized)
        #expect(model.canReadLibrary)
    }

    @Test func limitedAccessStillReads() {
        let (model, _, _, defaults, suite) = makeModel(access: .limited)
        defer { defaults.removePersistentDomain(forName: suite) }

        model.refresh()
        #expect(model.canReadLibrary)
        #expect(model.library.access.isLimited)
    }

    @Test func onboardingCompletionPersists() {
        let (model, _, _, defaults, suite) = makeModel()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(!model.hasCompletedOnboarding)
        model.completeOnboarding()
        #expect(model.hasCompletedOnboarding)

        let restored = AppModel(
            photos: FakePhotoLibrary(),
            storage: FakeStorage(),
            purchases: FakePurchases(),
            defaults: defaults
        )
        #expect(restored.hasCompletedOnboarding)

        model.resetOnboarding()
        #expect(!model.hasCompletedOnboarding)
    }

    @Test func limitedPickerAndSettingsAreForwarded() {
        let (model, photos, _, defaults, suite) = makeModel(access: .limited)
        defer { defaults.removePersistentDomain(forName: suite) }

        model.presentLimitedPicker()
        model.openSettings()

        #expect(photos.didPresentLimitedPicker)
        #expect(photos.didOpenSettings)
    }

    @Test func noProductsMeansNoSupportRow() async {
        let (model, _, _, defaults, suite) = makeModel()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(!model.purchases.supportsTips)
        let products = await model.purchases.loadSupporterProducts()
        #expect(products.isEmpty)
    }
}
