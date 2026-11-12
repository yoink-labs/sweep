import Foundation
import Photos
import PhotosUI
import UIKit

/// The app's view of the photo library, narrowed to what the UI needs and
/// fully replaceable in tests.
@MainActor
protocol PhotoLibraryProviding: AnyObject {
    var access: PhotoAccessState { get }
    func requestAccess() async -> PhotoAccessState
    func summary() -> LibrarySummary
    func presentLimitedPicker()
    func openSettings()
}

/// Reads PhotoKit on the main actor. Everything here is a cheap fetch or a
/// count; decoding and Vision work live in the scan engine, off the main actor.
@MainActor
final class PhotoLibraryService: PhotoLibraryProviding {
    private let library: PHPhotoLibrary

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

    func summary() -> LibrarySummary {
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

        let photos = PHAsset.fetchAssets(with: .image, options: nil).count
        let videos = PHAsset.fetchAssets(with: .video, options: nil).count

        return LibrarySummary(
            photoCount: photos,
            videoCount: videos,
            screenshotCount: screenshotCount(),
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

    private func screenshotCount() -> Int {
        let collections = PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .smartAlbumScreenshots,
            options: nil
        )
        guard let album = collections.firstObject else { return 0 }
        return PHAsset.fetchAssets(in: album, options: nil).count
    }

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
