import Foundation
import Photos
import PhotosUI
import UIKit

/// The app's view of the photo library, narrowed to what the UI needs and
/// fully replaceable in tests.
@MainActor
protocol PhotoLibraryProviding: AnyObject {
    var access: PhotoAccessState { get }

    /// Called on the main actor whenever PhotoKit reports a library change.
    var onLibraryChange: (@MainActor () -> Void)? { get set }

    func requestAccess() async -> PhotoAccessState
    func summary() async -> LibrarySummary
    func presentLimitedPicker()
    func openSettings()
}

/// Reads PhotoKit on the main actor, but counts assets off it. The counts are
/// three fetches, which is cheap for a small library and not for a 50k one, so
/// they never run on the main thread.
@MainActor
final class PhotoLibraryService: PhotoLibraryProviding {
    var onLibraryChange: (@MainActor () -> Void)? {
        didSet {
            startObservingIfNeeded()
        }
    }

    private let library: PHPhotoLibrary
    private var observer: ChangeObserver?

    init(library: PHPhotoLibrary = .shared()) {
        self.library = library
    }

    var access: PhotoAccessState {
        PhotoAccessState(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    func requestAccess() async -> PhotoAccessState {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return PhotoAccessState(status)
    }

    func summary() async -> LibrarySummary {
        let state = access
        guard state.canRead else {
            return LibrarySummary(
                photoCount: 0,
                videoCount: 0,
                screenshotCount: 0,
                access: state,
                capturedAt: .now
            )
        }

        let counts = await Self.countLibrary()

        return LibrarySummary(
            photoCount: counts.photos,
            videoCount: counts.videos,
            screenshotCount: counts.screenshots,
            access: state,
            capturedAt: .now
        )
    }

    func presentLimitedPicker() {
        guard let root = Self.topViewController() else { return }
        library.presentLimitedLibraryPicker(from: root)
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    // MARK: Observation

    private func startObservingIfNeeded() {
        guard observer == nil else { return }
        observer = ChangeObserver(library: library) { [weak self] in
            self?.onLibraryChange?()
        }
    }

    // MARK: Counting, off the main actor

    private struct LibraryCounts: Sendable {
        let photos: Int
        let videos: Int
        let screenshots: Int
    }

    private nonisolated static func countLibrary() async -> LibraryCounts {
        await Task.detached(priority: .userInitiated) {
            let photos = PHAsset.fetchAssets(with: .image, options: nil).count
            let videos = PHAsset.fetchAssets(with: .video, options: nil).count

            let screenshots: Int = {
                let collections = PHAssetCollection.fetchAssetCollections(
                    with: .smartAlbum,
                    subtype: .smartAlbumScreenshots,
                    options: nil
                )
                guard let album = collections.firstObject else { return 0 }
                return PHAsset.fetchAssets(in: album, options: nil).count
            }()

            return LibraryCounts(photos: photos, videos: videos, screenshots: screenshots)
        }.value
    }

    // MARK: Helpers

    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first

        guard var controller = scene?.keyWindow?.rootViewController else { return nil }
        while let presented = controller.presentedViewController {
            controller = presented
        }
        return controller
    }
}

/// Bridges PhotoKit's change callback to the main actor. Holding this object is
/// what keeps the registration alive; its `deinit` unregisters.
private final class ChangeObserver: NSObject, PHPhotoLibraryChangeObserver, @unchecked Sendable {
    private let library: PHPhotoLibrary
    private let onChange: @MainActor () -> Void

    init(library: PHPhotoLibrary, onChange: @escaping @MainActor () -> Void) {
        self.library = library
        self.onChange = onChange
        super.init()
        library.register(self)
    }

    deinit {
        library.unregisterChangeObserver(self)
    }

    func photoLibraryDidChange(_ changeInstance: PHChange) {
        Task { @MainActor [weak self] in
            self?.onChange()
        }
    }
}

extension PhotoAccessState {
    init(_ status: PHAuthorizationStatus) {
        switch status {
        case .notDetermined: self = .notDetermined
        case .restricted: self = .restricted
        case .denied: self = .denied
        case .authorized: self = .authorized
        case .limited: self = .limited
        @unknown default: self = .denied
        }
    }
}
