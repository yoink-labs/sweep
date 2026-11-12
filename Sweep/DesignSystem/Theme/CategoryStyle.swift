import SwiftUI

extension CleanupCategory {
    /// One hue per category, all drawn from the same cold-light family with
    /// two warm exceptions, so the storage meter and tiles read as a set.
    var tint: Color {
        switch self {
        case .duplicates: SweepColor.cyan
        case .similar: Color(hex: 0xB9A6FF)
        case .bursts: Color(hex: 0x8FE3C0)
        case .screenshots: SweepColor.amber
        case .videos: Color(hex: 0xFF9A76)
        case .blurry: Color(hex: 0xC9D3DC)
        case .contacts: SweepColor.paperDim
        }
    }

    /// What the review screen says about the category, in a person's terms.
    var explanation: String {
        switch self {
        case .duplicates: "Exact copies of the same photo. Sweep keeps the best one of each and marks the rest."
        case .similar: "Several shots of the same moment. Pick the one to keep; nothing is marked until you choose."
        case .bursts: "Frames from a burst. The frame the camera picked stays; the rest are marked."
        case .screenshots: "Every screenshot, oldest first. Nothing is marked until you choose."
        case .videos: "Every video, largest first."
        case .blurry: "Photos that measured soft. Worth a look, nothing is marked for you."
        case .contacts: "The same person saved twice."
        }
    }
}
