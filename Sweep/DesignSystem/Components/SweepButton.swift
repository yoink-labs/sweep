import SwiftUI

/// The one action shape. A plate, not a pill. Primary is bare paper with ink
/// lettering, like a stamp on the drawing.
struct SweepButton: View {
    enum Kind {
        case primary
        case secondary
        case danger
        case quiet
    }

    let title: String
    var detail: String?
    var systemImage: String?
    var kind: Kind = .primary
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            SweepHaptics.tap()
            action()
        } label: {
            HStack(spacing: Space.x3) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .semibold))
                        .accessibilityHidden(true)
                }

                Text(title)
                    .font(SweepFont.text(.headline, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: Space.x2)

                if let detail {
                    Text(detail)
                        .font(SweepFont.mono(.caption2, weight: .medium))
                        .opacity(0.62)
                }

                if kind != .quiet {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .semibold))
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, Space.x5)
            .frame(minHeight: 54)
            .background(background)
            .overlay {
                Rectangle()
                    .strokeBorder(border, lineWidth: 0.75)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressPlateStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.38)
        .accessibilityLabel(title)
    }

    @ViewBuilder
    private var background: some View {
        switch kind {
        case .primary: SweepColor.paper
        case .secondary, .danger: Color.clear
        case .quiet: Color.clear
        }
    }

    private var foreground: Color {
        switch kind {
        case .primary: SweepColor.ink
        case .secondary: SweepColor.paper
        case .danger: SweepColor.vermilion
        case .quiet: SweepColor.paperDim
        }
    }

    private var border: Color {
        switch kind {
        case .primary: .clear
        case .secondary: SweepColor.hairline
        case .danger: SweepColor.vermilion.opacity(0.45)
        case .quiet: .clear
        }
    }
}

struct PressPlateStyle: ButtonStyle {
    var scale: CGFloat = 0.995

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

/// A square tool button on the top rail. Hairline, never a bubble.
struct SweepIconButton: View {
    let systemName: String
    let label: String
    var tint: Color = SweepColor.paperDim
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            SweepHaptics.tap()
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 40, height: 40)
                .overlay {
                    Rectangle()
                        .strokeBorder(SweepColor.hairline, lineWidth: 0.75)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressPlateStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}
