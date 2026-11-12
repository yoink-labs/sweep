import SwiftUI

/// The one action shape: a continuous rounded slab. Primary is paper with ink
/// lettering; danger is the warm signal, used only for deleting.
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

                if let detail {
                    Spacer(minLength: Space.x2)
                    Text(detail)
                        .font(SweepFont.text(.subheadline, weight: .medium))
                        .monospacedDigit()
                        .opacity(0.7)
                        .lineLimit(1)
                }

            }
            .foregroundStyle(foreground)
            .padding(.horizontal, Space.x5)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(background, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .strokeBorder(border, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
        }
        .buttonStyle(PressPlateStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.38)
        .accessibilityLabel(title)
    }

    private var background: Color {
        switch kind {
        case .primary: SweepColor.paper
        case .secondary: SweepColor.blue
        case .danger: SweepColor.vermilion
        case .quiet: Color.clear
        }
    }

    private var foreground: Color {
        switch kind {
        case .primary: SweepColor.ink
        case .secondary: SweepColor.paper
        case .danger: Color(hex: 0x1A0703)
        case .quiet: SweepColor.paperDim
        }
    }

    private var border: Color {
        switch kind {
        case .primary: .clear
        case .secondary: SweepColor.hairline
        case .danger: .clear
        case .quiet: .clear
        }
    }
}

struct PressPlateStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

/// A round tool button.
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
                .frame(width: 44, height: 44)
                .background(SweepColor.paper.opacity(0.06), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressPlateStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}
