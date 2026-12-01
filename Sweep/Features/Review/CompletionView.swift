import SwiftUI

/// The moment after a delete. The number is the sum of the measured sizes of
/// what iOS just removed, and the copy says where it went.
struct CompletionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let receipt: CleanupReceipt
    var onDone: () -> Void

    @State private var appeared = false

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > proxy.size.height && proxy.size.width >= LayoutMetrics.twoColumnThreshold
            ZStack {
                BlueprintBackground()
                if !reduceMotion {
                    ConfettiField(isActive: appeared)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                Group {
                    if isWide {
                        HStack(spacing: Space.x9) {
                            figure.frame(maxWidth: .infinity)
                            VStack(alignment: .leading, spacing: Space.x6) {
                                copy(alignment: .leading)
                                actions
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        VStack(spacing: Space.x7) {
                            Spacer(minLength: 0)
                            figure
                            copy(alignment: .center)
                            Spacer(minLength: 0)
                            actions
                        }
                    }
                }
                .padding(LayoutMetrics.pageMargin)
                .frame(maxWidth: LayoutMetrics.maxContentWidth)
            }
        }
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear {
            withAnimation(reduceMotion ? .none : .spring(response: 0.7, dampingFraction: 0.72)) {
                appeared = true
            }
        }
    }

    private var figure: some View {
        let parts = ByteFormat.parts(receipt.bytes)
        return VStack(spacing: Space.x2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(parts.value)
                    .font(.system(size: 96, weight: .regular, design: .serif))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(parts.unit)
                    .font(SweepFont.serif(.title))
                    .foregroundStyle(SweepColor.paperDim)
            }
            .foregroundStyle(SweepColor.paper)
            .scaleEffect(appeared ? 1 : 0.8)
            .opacity(appeared ? 1 : 0)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(ByteFormat.spoken(receipt.bytes))
            .accessibilityIdentifier("completion.bytes")

            Capsule()
                .fill(SweepColor.cyan)
                .frame(width: appeared ? 120 : 0, height: 3)
        }
    }

    private func copy(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: Space.x3) {
            Text("Sweet, that's out of your library.")
                .font(SweepFont.serif(.title))
                .foregroundStyle(SweepColor.paper)
                .accessibilityAddTraits(.isHeader)
            Text("\(receipt.count.formatted()) \(receipt.count == 1 ? "item is" : "items are") in Recently Deleted. iOS gives the space back when you empty it there, or by itself after 30 days.\(receipt.keptCount > 0 ? " Sweep kept \(receipt.keptCount) \(receipt.keptCount == 1 ? "photo" : "photos") so you didn't lose the only copy." : "")\(receipt.hasUnknownSizes ? " Some sizes weren't reported, so the real total may be higher." : "")")
                .font(SweepFont.text(.callout))
                .foregroundStyle(SweepColor.paperDim)
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: LayoutMetrics.maxTextWidth)
        }
    }

    private var actions: some View {
        VStack(spacing: Space.x2) {
            SweepButton(title: "Done") {
                onDone()
                dismiss()
            }
            .accessibilityIdentifier("completion.done")
            SweepButton(title: "Open Photos", kind: .quiet) {
                if let url = URL(string: "photos-redirect://") { openURL(url) }
            }
        }
        .frame(maxWidth: 420)
    }
}

/// A short burst of paper scraps in the palette. Purely decorative and
/// skipped entirely under Reduce Motion.
struct ConfettiField: View {
    let isActive: Bool
    @State private var start = Date.now

    private struct Piece {
        let x: Double, delay: Double, speed: Double, spin: Double, size: Double, color: Color, drift: Double
    }

    private let pieces: [Piece] = {
        var rng = SystemRandomNumberGenerator()
        let colors = [SweepColor.cyan, SweepColor.amber, SweepColor.paper, Color(hex: 0xB9A6FF), Color(hex: 0x8FE3C0)]
        return (0..<70).map { _ in
            Piece(
                x: Double.random(in: 0...1, using: &rng),
                delay: Double.random(in: 0...0.5, using: &rng),
                speed: Double.random(in: 0.35...0.8, using: &rng),
                spin: Double.random(in: -6...6, using: &rng),
                size: Double.random(in: 5...10, using: &rng),
                color: colors.randomElement(using: &rng)!,
                drift: Double.random(in: -40...40, using: &rng)
            )
        }
    }()

    var body: some View {
        TimelineView(.animation(paused: !isActive)) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(start)
                guard elapsed < 4.5 else { return }
                for piece in pieces {
                    let t = max(0, elapsed - piece.delay)
                    let y = -20 + t * piece.speed * size.height * 0.9
                    guard y < size.height + 20 else { continue }
                    let x = piece.x * size.width + sin(t * 2 + piece.spin) * piece.drift
                    let fade = max(0, 1 - t / 4)
                    var pieceContext = context
                    pieceContext.opacity = fade
                    pieceContext.translateBy(x: x, y: y)
                    pieceContext.rotate(by: .radians(t * piece.spin))
                    pieceContext.fill(
                        Path(CGRect(x: -piece.size / 2, y: -piece.size / 4, width: piece.size, height: piece.size / 2)),
                        with: .color(piece.color)
                    )
                }
            }
        }
        .onChange(of: isActive) { _, active in if active { start = .now } }
        .accessibilityHidden(true)
    }
}
