import SwiftUI

/// The one big action, centred under the phone. A paper disc inside a ring
/// that fills as the scan runs. Idle, it breathes; scanning, it becomes Stop.
struct ScanOrb: View {
    enum Mode: Equatable {
        case scan
        case scanning(Double)
        case review
        case disabled
    }

    let mode: Mode
    var title: String
    var size: CGFloat = 148
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    private var progress: Double {
        if case let .scanning(value) = mode { return value }
        return 0
    }

    private var isScanning: Bool {
        if case .scanning = mode { return true }
        return false
    }

    var body: some View {
        Button {
            SweepHaptics.tap()
            action()
        } label: {
            ZStack {
                // Halo.
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [SweepColor.cyan.opacity(isScanning ? 0.34 : 0.22), .clear],
                            center: .center,
                            startRadius: size * 0.3,
                            endRadius: size * 0.78
                        )
                    )
                    .frame(width: size * 1.6, height: size * 1.6)
                    .scaleEffect(breathe ? 1.06 : 0.94)
                    .opacity(mode == .disabled ? 0 : 1)

                // Track and progress.
                Circle()
                    .stroke(SweepColor.paper.opacity(0.10), lineWidth: 3)
                    .frame(width: size + 18, height: size + 18)
                Circle()
                    .trim(from: 0, to: max(0.001, progress))
                    .stroke(SweepColor.cyan, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: size + 18, height: size + 18)
                    .shadow(color: SweepColor.cyan.opacity(0.7), radius: 6)
                    .opacity(isScanning ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.35), value: progress)

                // Disc.
                Circle()
                    .fill(isScanning ? SweepColor.paper.opacity(0.08) : SweepColor.paper)
                    .overlay {
                        Circle().strokeBorder(SweepColor.paper.opacity(isScanning ? 0.22 : 0), lineWidth: 1)
                    }
                    .frame(width: size, height: size)
                    .shadow(color: .black.opacity(0.35), radius: 18, y: 10)

                VStack(spacing: 2) {
                    Text(title)
                        .font(SweepFont.serif(.title2, weight: .regular))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    if isScanning {
                        Text("\(Int((progress * 100).rounded()))%")
                            .font(SweepFont.text(.footnote, weight: .medium))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .opacity(0.7)
                    }
                }
                .foregroundStyle(isScanning ? SweepColor.paper : SweepColor.ink)
                .padding(.horizontal, Space.x4)
                .frame(width: size)
            }
            .frame(width: size + 24, height: size + 24)
            .contentShape(Circle())
        }
        .buttonStyle(PressPlateStyle(scale: 0.95))
        .disabled(mode == .disabled)
        .opacity(mode == .disabled ? 0.4 : 1)
        .accessibilityLabel(title)
        .accessibilityValue(isScanning ? "\(Int((progress * 100).rounded())) percent" : "")
        .onAppear { startBreathing() }
        .onChange(of: reduceMotion) { _, _ in startBreathing() }
    }

    private func startBreathing() {
        guard !reduceMotion else {
            breathe = false
            return
        }
        withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
            breathe = true
        }
    }
}
