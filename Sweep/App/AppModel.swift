import Foundation
import Observation

/// The app's single source of truth. It owns the services, the device reading
/// and library summary, and the onboarding flag. Screens read it; they never
/// talk to PhotoKit or the file system themselves.
@Observable
@MainActor
final class AppModel {
    // MARK: Readings

    private(set) var storage: StorageSnapshot = .unavailable
    private(set) var library: LibrarySummary = .empty
    private(set) var lastRefreshed: Date?

    /// Onboarding completion survives launches.
    var hasCompletedOnboarding: Bool

    // MARK: Services

    private let photos: PhotoLibraryProviding
    private let storageReader: DeviceStorageProviding
    private let defaults: UserDefaults
    let purchases: PurchasesService

    private static let onboardingKey = "sweep.onboarding.completed"

    init(
        photos: PhotoLibraryProviding,
        storage: DeviceStorageProviding,
        purchases: PurchasesService,
        defaults: UserDefaults = .standard,
        onboardingOverride: Bool? = nil
    ) {
        self.photos = photos
        self.storageReader = storage
        self.purchases = purchases
        self.defaults = defaults
        self.hasCompletedOnboarding = onboardingOverride
            ?? defaults.bool(forKey: Self.onboardingKey)
    }

    // MARK: Access

    var photoAccess: PhotoAccessState {
        library.access
    }

    var canReadLibrary: Bool {
        library.access.canRead
    }

    // MARK: Actions

    /// Re-reads the device and the library. Both are cheap, real readings.
    func refresh() {
        storage = storageReader.snapshot()
        library = photos.summary()
        lastRefreshed = .now
    }

    /// Shows the system photo prompt and picks up whatever access results.
    func requestPhotoAccess() async {
        _ = await photos.requestAccess()
        refresh()
    }

    func presentLimitedPicker() {
        photos.presentLimitedPicker()
    }

    func openSettings() {
        photos.openSettings()
    }

    // MARK: Onboarding

    func completeOnboarding() {
        hasCompletedOnboarding = true
        defaults.set(true, forKey: Self.onboardingKey)
    }

    func resetOnboarding() {
        hasCompletedOnboarding = false
        defaults.removeObject(forKey: Self.onboardingKey)
    }
}
