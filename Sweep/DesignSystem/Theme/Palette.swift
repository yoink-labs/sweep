import SwiftUI

extension Color {
    /// Builds a color from a packed 0xRRGGBB value.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

/// Sweep's world: a cyanotype survey of the phone's interior.
///
/// Deep Prussian ink, bone paper, and one warm signal. The app is drawn like a
/// technical plate: hairlines, measurements, figure numbers. Nothing here is a
/// soft glass card, and no colour is used just to fill space.
enum SweepColor {
    // MARK: Paper and ink

    static let ink = Color(hex: 0x061420)
    static let inkDeep = Color(hex: 0x030A12)
    static let blue = Color(hex: 0x0B2A40)
    static let blueLift = Color(hex: 0x113A55)

    static let paper = Color(hex: 0xEFE6D3)
    static let paperFlat = Color(hex: 0xE4D9C3)

    /// 7.4:1 on ink.
    static let paperDim = Color(hex: 0xEFE6D3, opacity: 0.68)
    /// Small annotations only.
    static let paperFaint = Color(hex: 0xEFE6D3, opacity: 0.44)

    // MARK: Signal

    /// Cyanotype light: the primary accent.
    static let cyan = Color(hex: 0x9BE8FF)
    static let cyanDeep = Color(hex: 0x2E9FC4)
    /// Warmth, completion, the thing that was freed.
    static let amber = Color(hex: 0xFFC46B)
    /// Delete, risk, the sunk cost of clutter.
    static let vermilion = Color(hex: 0xFF5C3A)

    // MARK: Semantic

    static let accent = cyan
    static let caution = amber
    static let destructive = vermilion
    static let textPrimary = paper
    static let textSecondary = paperDim
    static let textTertiary = paperFaint

    static let hairline = Color(hex: 0xEFE6D3, opacity: 0.17)
    static let hairlineSoft = Color(hex: 0xEFE6D3, opacity: 0.09)
    static let surface = Color(hex: 0xEFE6D3, opacity: 0.035)

    static func alpha(_ color: Color, _ opacity: Double) -> Color {
        color.opacity(opacity)
    }
}

/// Fill styles. Deliberately flat: this world has no glossy gradients.
enum SweepGradient {
    static let ink = LinearGradient(
        colors: [Color(hex: 0x0A2538), SweepColor.ink, SweepColor.inkDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let plate = LinearGradient(
        colors: [SweepColor.paper.opacity(0.055), SweepColor.paper.opacity(0.012)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// A blueprint wash for the top of a screen: cold light from one corner.
    static let wash = RadialGradient(
        colors: [SweepColor.cyan.opacity(0.13), .clear],
        center: .topTrailing,
        startRadius: 10,
        endRadius: 620
    )

    static let warmWash = RadialGradient(
        colors: [SweepColor.vermilion.opacity(0.09), .clear],
        center: .bottomLeading,
        startRadius: 10,
        endRadius: 560
    )
}
