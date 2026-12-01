import SwiftUI

/// Three voices, each with a job:
///
/// - **New York (serif)** carries the human sentence on each screen.
/// - **SF Mono** carries every measurement, index and annotation, like the
///   lettering on a survey.
/// - **SF Pro** carries body copy and controls.
///
/// All three scale with Dynamic Type. Fixed sizes are used only for numbers
/// that must hold their column width, and those are built from `@ScaledMetric`
/// at the call site.
enum SweepFont {
    static func serif(_ style: Font.TextStyle = .largeTitle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .serif).weight(weight)
    }

    static func mono(_ style: Font.TextStyle = .caption, weight: Font.Weight = .medium) -> Font {
        .system(style, design: .monospaced).weight(weight)
    }

    static func mono(size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, design: .monospaced).weight(weight)
    }

    static func text(_ style: Font.TextStyle = .body, weight: Font.Weight = .regular) -> Font {
        .system(style).weight(weight)
    }
}

extension View {
    /// The editorial headline voice.
    func sweepSerif(_ style: Font.TextStyle = .largeTitle) -> some View {
        font(SweepFont.serif(style))
            .tracking(-0.4)
            .foregroundStyle(SweepColor.paper)
    }

    /// Body copy: quiet, comfortable, never pure white.
    func sweepBody(_ style: Font.TextStyle = .body) -> some View {
        font(SweepFont.text(style))
            .foregroundStyle(SweepColor.paperDim)
            .lineSpacing(4)
    }

    /// A drafting annotation. Short, uppercase, widely tracked, small.
    func sweepAnnotation(_ color: Color = SweepColor.paperFaint) -> some View {
        font(SweepFont.mono(.caption2, weight: .medium))
            .tracking(1.3)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }

    /// Sentence-case UI label in the mono voice.
    func sweepMonoLabel(_ color: Color = SweepColor.paperDim) -> some View {
        font(SweepFont.mono(.caption, weight: .medium))
            .foregroundStyle(color)
    }

    /// Tabular digits for anything that can change in place.
    func sweepNumeric() -> some View {
        monospacedDigit()
            .contentTransition(.numericText())
    }
}
