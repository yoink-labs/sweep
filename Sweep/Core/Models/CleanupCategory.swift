import Foundation

/// Every kind of clutter Sweep can find. The order is the order we show them:
/// the biggest wins first, contacts last because they are a separate library.
enum CleanupCategory: String, CaseIterable, Identifiable, Sendable {
    case duplicates
    case similar
    case screenshots
    case videos
    case bursts
    case blurry
    case contacts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .duplicates: "Duplicates"
        case .similar: "Similar shots"
        case .screenshots: "Screenshots"
        case .videos: "Large videos"
        case .bursts: "Bursts"
        case .blurry: "Blurry photos"
        case .contacts: "Duplicate contacts"
        }
    }

    /// One line that says what the category actually contains.
    var blurb: String {
        switch self {
        case .duplicates: "Pixel-for-pixel copies"
        case .similar: "The same moment, several times"
        case .screenshots: "Screen captures you have finished with"
        case .videos: "The heaviest clips on the phone"
        case .bursts: "Every frame from one press"
        case .blurry: "Soft focus and motion blur"
        case .contacts: "The same person saved twice"
        }
    }

    var systemImage: String {
        switch self {
        case .duplicates: "square.on.square"
        case .similar: "photo.stack"
        case .screenshots: "camera.viewfinder"
        case .videos: "film.stack"
        case .bursts: "square.stack.3d.down.right"
        case .blurry: "camera.filters"
        case .contacts: "person.2"
        }
    }

    var isPhotoLibrary: Bool {
        self != .contacts
    }
}
