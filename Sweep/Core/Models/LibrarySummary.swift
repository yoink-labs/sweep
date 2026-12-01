import Foundation

/// What the app is allowed to read from the photo library, in terms the UI can
/// show without knowing about PhotoKit.
enum PhotoAccessState: String, Sendable, Equatable, CaseIterable {
    case notDetermined
    case denied
    case restricted
    case limited
    case authorized

    var canRead: Bool {
        self == .authorized || self == .limited
    }

    var isLimited: Bool {
        self == .limited
    }

    var title: String {
        switch self {
        case .notDetermined: "Photo access not set"
        case .denied: "Photo access is off"
        case .restricted: "Photo access is restricted"
        case .limited: "Limited photo access"
        case .authorized: "Full photo access"
        }
    }
}

/// A cheap, real summary of the library. No image decoding, no estimates:
/// counts come from PhotoKit and nothing else.
struct LibrarySummary: Equatable, Sendable {
    var photoCount: Int
    var videoCount: Int
    /// Screenshots are a subset of `photoCount`; the UI says so.
    var screenshotCount: Int
    var access: PhotoAccessState
    var capturedAt: Date

    static let empty = LibrarySummary(
        photoCount: 0,
        videoCount: 0,
        screenshotCount: 0,
        access: .notDetermined,
        capturedAt: .distantPast
    )

    var totalAssets: Int {
        photoCount + videoCount
    }

    var hasContent: Bool {
        totalAssets > 0
    }
}
