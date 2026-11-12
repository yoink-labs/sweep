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

    @Test func refreshReadsDeviceAndLibrary() async {
        let (model, _, _, defaults, suite) = makeModel()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(!model.storage.isAvailable)
        await model.refresh()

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

    @Test func limitedAccessStillReads() async {
        let (model, _, _, defaults, suite) = makeModel(access: .limited)
        defer { defaults.removePersistentDomain(forName: suite) }

        await model.refresh()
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

    @Test func aLibraryChangeRefreshesTheCounts() async {
        let (model, photos, _, defaults, suite) = makeModel()
        defer { defaults.removePersistentDomain(forName: suite) }

        await model.refresh()
        #expect(model.library.photoCount == 10)

        photos.summaryValue = LibrarySummary(
            photoCount: 44,
            videoCount: 9,
            screenshotCount: 6,
            access: .authorized,
            capturedAt: .now
        )
        photos.simulateLibraryChange()

        let updated = await waitUntil { model.library.photoCount == 44 }
        #expect(updated)
        #expect(model.library.videoCount == 9)
    }

    @Test func newerRefreshWinsOverAnOlderOne() async {
        let (model, photos, _, defaults, suite) = makeModel()
        defer { defaults.removePersistentDomain(forName: suite) }

        photos.summaryValue = LibrarySummary(
            photoCount: 10,
            videoCount: 0,
            screenshotCount: 0,
            access: .authorized,
            capturedAt: .now
        )
        await model.refresh()

        photos.summaryValue = LibrarySummary(
            photoCount: 50,
            videoCount: 0,
            screenshotCount: 0,
            access: .authorized,
            capturedAt: .now
        )
        await model.refresh()
        #expect(model.library.photoCount == 50)
    }

    /// Polls the main actor instead of sleeping on a fixed deadline, so the
    /// change notification's unstructured task can run.
    private func waitUntil(
        timeout: Duration = .seconds(2),
        _ condition: @MainActor () -> Bool
    ) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while clock.now < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    @Test func noProductsMeansNoSupportRow() async {
        let (model, _, _, defaults, suite) = makeModel()
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(!model.purchases.supportsTips)
        let products = await model.purchases.loadSupporterProducts()
        #expect(products.isEmpty)
    }
}
