#if DEBUG
import Foundation

/// A deterministic library for UI tests and previews. It never runs in a
/// release build and never talks to PhotoKit.
@MainActor
final class PreviewPhotoLibraryService: PhotoLibraryProviding {
    private(set) var access: PhotoAccessState
    var onLibraryChange: (@MainActor () -> Void)?

    init(access: PhotoAccessState = .authorized) {
        self.access = access
    }

    func requestAccess() async -> PhotoAccessState {
        access
    }

    func summary() async -> LibrarySummary {
        guard access.canRead else {
            return LibrarySummary(
                photoCount: 0,
                videoCount: 0,
                screenshotCount: 0,
                access: access,
                capturedAt: .now
            )
        }

        return LibrarySummary(
            photoCount: 320,
            videoCount: 26,
            screenshotCount: 48,
            access: access,
            capturedAt: .now
        )
    }

    func presentLimitedPicker() {}

    func openSettings() {}
}
#endif
