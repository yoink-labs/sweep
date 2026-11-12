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
    let scan: ScanModel
    let thumbnails: ThumbnailProviding

    private static let onboardingKey = "sweep.onboarding.completed"

    /// Coalesces overlapping refreshes: only the newest result is published.
    private var refreshGeneration = 0

    init(
        photos: PhotoLibraryProviding,
        storage: DeviceStorageProviding,
        purchases: PurchasesService,
        scanner: LibraryScanning = PhotoKitScanner(),
        thumbnails: ThumbnailProviding? = nil,
        defaults: UserDefaults = .standard,
        onboardingOverride: Bool? = nil
    ) {
        self.photos = photos
        self.storageReader = storage
        self.purchases = purchases
        self.scan = ScanModel(scanner: scanner)
        self.thumbnails = thumbnails ?? PhotoKitThumbnails()
        self.defaults = defaults
        self.hasCompletedOnboarding = onboardingOverride
            ?? defaults.bool(forKey: Self.onboardingKey)

        photos.onLibraryChange = { [weak self] in
            guard let self else { return }
            Task {
                await self.refresh()
                await self.scan.reconcileWithLibrary()
            }
        }
    }

    // MARK: Access

    var photoAccess: PhotoAccessState {
        library.access
    }

    var canReadLibrary: Bool {
        library.access.canRead
    }

    // MARK: Actions

    /// Re-reads the device and the library. The storage read is instant; the
    /// PhotoKit counts are fetched off the main actor.
    func refresh() async {
        refreshGeneration += 1
        let generation = refreshGeneration

        let snapshot = storageReader.snapshot()
        let summary = await photos.summary()

        guard generation == refreshGeneration else { return }

        storage = snapshot
        library = summary
        lastRefreshed = .now

        // If access was turned off in Settings, forget what was found.
        if !summary.access.canRead, scan.hasResult || scan.isScanning {
            scan.reset()
        }
    }

    /// Shows the system photo prompt and picks up whatever access results.
    func requestPhotoAccess() async {
        _ = await photos.requestAccess()
        await refresh()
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
