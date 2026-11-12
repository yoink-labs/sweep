import SwiftUI

enum Space {
    static let x1: CGFloat = 4
    static let x2: CGFloat = 8
    static let x3: CGFloat = 12
    static let x4: CGFloat = 16
    static let x5: CGFloat = 20
    static let x6: CGFloat = 24
    static let x7: CGFloat = 32
    static let x8: CGFloat = 40
    static let x9: CGFloat = 56
    static let x10: CGFloat = 72
}

enum Radius {
    static let plate: CGFloat = 18
    static let tile: CGFloat = 12
    static let button: CGFloat = 18
    static let chip: CGFloat = 8
    static let round: CGFloat = 999
}

enum LayoutMetrics {
    static let maxContentWidth: CGFloat = 1080
    /// Below this width the dashboard stacks; above it, two columns.
    static let twoColumnThreshold: CGFloat = 700
    static let pageMargin: CGFloat = 20
    static let minTapTarget: CGFloat = 44
    static let maxTextWidth: CGFloat = 540
    /// The drafting grid.
    static let gridStep: CGFloat = 32
}
