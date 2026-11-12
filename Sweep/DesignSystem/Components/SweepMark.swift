import SwiftUI

/// The Sweep registration mark: a survey circle, a crosshair, an open sweep,
/// and one warm point where the sweep has reached.
struct SweepMark: View {
    var size: CGFloat = 20
    var tint: Color = SweepColor.cyan
    var showsHead: Bool = true

    var body: some View {
        Canvas { context, canvasSize in
            let rect = CGRect(origin: .zero, size: canvasSize)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let radius = min(rect.width, rect.height) / 2 - 1.5

            let circle = Path(ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
            context.stroke(circle, with: .color(tint.opacity(0.28)), lineWidth: 0.75)

            var cross = Path()
            cross.move(to: CGPoint(x: center.x - radius - 2.5, y: center.y))
            cross.addLine(to: CGPoint(x: center.x - radius + 1.5, y: center.y))
            cross.move(to: CGPoint(x: center.x + radius - 1.5, y: center.y))
            cross.addLine(to: CGPoint(x: center.x + radius + 2.5, y: center.y))
            cross.move(to: CGPoint(x: center.x, y: center.y - radius - 2.5))
            cross.addLine(to: CGPoint(x: center.x, y: center.y - radius + 1.5))
            cross.move(to: CGPoint(x: center.x, y: center.y + radius - 1.5))
            cross.addLine(to: CGPoint(x: center.x, y: center.y + radius + 2.5))
            context.stroke(cross, with: .color(tint.opacity(0.45)), lineWidth: 0.75)

            var sweep = Path()
            sweep.addArc(
                center: center,
                radius: radius * 0.72,
                startAngle: .degrees(-38),
                endAngle: .degrees(138),
                clockwise: false
            )
            context.stroke(
                sweep,
                with: .color(tint),
                style: StrokeStyle(lineWidth: 1.8, lineCap: .round)
            )

            if showsHead {
                let angle = -38.0 * .pi / 180
                let head = CGPoint(
                    x: center.x + radius * 0.72 * cos(angle),
                    y: center.y + radius * 0.72 * sin(angle)
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: head.x - 1.6, y: head.y - 1.6, width: 3.2, height: 3.2)),
                    with: .color(SweepColor.vermilion)
                )
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A small rectangular tag in the drafting language.
struct Tag: View {
    let text: String
    var tint: Color = SweepColor.paperFaint
    var isFilled: Bool = false

    var body: some View {
        Text(text)
            .sweepAnnotation(isFilled ? SweepColor.ink : tint)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(isFilled ? tint : Color.clear)
            .overlay {
                Rectangle()
                    .strokeBorder(isFilled ? Color.clear : tint.opacity(0.32), lineWidth: 0.75)
            }
            .accessibilityElement(children: .combine)
    }
}

/// Storage as a measuring rule: a used band, a warm marker at the boundary,
/// and 40 ticks. Never a rounded progress pill.
struct RulerBar: View {
    let usedFraction: Double
    var isAvailable: Bool = true
    var accessibilitySummary: String?
    var height: CGFloat = 30

    private var clamped: Double {
        min(max(usedFraction, 0), 1)
    }

    var body: some View {
        Canvas { context, size in
            let width = size.width
            let bandHeight: CGFloat = 3
            let bandY = size.height - 19
            let ticksY = size.height - 11

            if isAvailable {
                let usedWidth = max(1.5, width * clamped)
                context.fill(
                    Path(CGRect(x: 0, y: bandY, width: usedWidth, height: bandHeight)),
                    with: .color(SweepColor.paper.opacity(0.52))
                )

                let markerX = min(max(usedWidth - 1, 0), width - 2)
                context.fill(
                    Path(CGRect(x: markerX, y: bandY - 4, width: 2, height: bandHeight + 8)),
                    with: .color(SweepColor.vermilion)
                )
            }

            let tickCount = 40
            for index in 0...tickCount {
                let x = width * CGFloat(index) / CGFloat(tickCount)
                let isMajor = index.isMultiple(of: 5)
                let tickHeight: CGFloat = isMajor ? 6 : 3
                var tick = Path()
                tick.move(to: CGPoint(x: x, y: ticksY))
                tick.addLine(to: CGPoint(x: x, y: ticksY + tickHeight))
                context.stroke(
                    tick,
                    with: .color(SweepColor.paper.opacity(isMajor ? 0.34 : 0.14)),
                    lineWidth: 0.75
                )
            }
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary ?? "Storage rule")
    }
}
