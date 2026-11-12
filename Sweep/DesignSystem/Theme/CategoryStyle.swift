import SwiftUI

extension CleanupCategory {
    /// Cyanotype is mostly two-tone with one warm spot colour. Categories stay
    /// inside that discipline so a screen never turns into a colour chart.
    var tint: Color {
        switch self {
        case .duplicates: SweepColor.cyan
        case .similar: SweepColor.cyanDeep
        case .screenshots: SweepColor.amber
        case .videos: SweepColor.amber
        case .bursts: SweepColor.paperDim
        case .blurry: SweepColor.paperFaint
        case .contacts: SweepColor.paperDim
        }
    }
}
