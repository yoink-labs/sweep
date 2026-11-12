import SwiftUI

/// A plate on the drawing: a hairline rectangle, almost square, with an
/// optional set of drafting corner marks. No blur, no shadow, no glass.
struct Plate<Content: View>: View {
    var padding: CGFloat = Space.x4
    var showsCorners: Bool = false
    var fill: Color = SweepColor.surface
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .background(fill)
            .overlay {
                Rectangle()
                    .strokeBorder(SweepColor.hairline, lineWidth: 0.75)
            }
            .overlay {
                if showsCorners {
                    DraftingCorners()
                        .stroke(SweepColor.cyan.opacity(0.45), lineWidth: 0.75)
                }
            }
            .clipShape(Rectangle())
    }
}

/// Four L-shaped marks, inset from the corners, like a registration plate.
struct DraftingCorners: Shape {
    var inset: CGFloat = 6
    var arm: CGFloat = 8

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let r = rect.insetBy(dx: inset, dy: inset)

        path.move(to: CGPoint(x: r.minX, y: r.minY + arm))
        path.addLine(to: CGPoint(x: r.minX, y: r.minY))
        path.addLine(to: CGPoint(x: r.minX + arm, y: r.minY))

        path.move(to: CGPoint(x: r.maxX - arm, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY + arm))

        path.move(to: CGPoint(x: r.maxX, y: r.maxY - arm))
        path.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        path.addLine(to: CGPoint(x: r.maxX - arm, y: r.maxY))

        path.move(to: CGPoint(x: r.minX + arm, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.maxY - arm))

        return path
    }
}

/// A horizontal rule in the plate language.
struct Hairline: View {
    var color: Color = SweepColor.hairline
    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: 0.75)
    }
}

/// A section marker: small mono label, hairline, optional value on the right.
struct SectionBar: View {
    let title: String
    var trailing: String?
    var tint: Color = SweepColor.paperFaint

    var body: some View {
        VStack(spacing: Space.x2) {
            HStack(alignment: .firstTextBaseline, spacing: Space.x3) {
                Text(title)
                    .sweepAnnotation(tint)
                Spacer(minLength: Space.x2)
                if let trailing {
                    Text(trailing)
                        .sweepAnnotation(SweepColor.paperFaint)
                }
            }
            Hairline()
        }
        .accessibilityElement(children: .combine)
    }
}

/// A drafting dimension: tick, rule, tick, label.
struct DimensionLine: View {
    let label: String
    var tint: Color = SweepColor.paperFaint

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 0) {
                Rectangle().fill(tint.opacity(0.8)).frame(width: 0.75, height: 7)
                Rectangle().fill(tint.opacity(0.45)).frame(height: 0.75)
                Rectangle().fill(tint.opacity(0.8)).frame(width: 0.75, height: 7)
            }
            Text(label)
                .sweepAnnotation(tint)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A measurement readout: big mono number, small unit, annotation caption.
struct Readout: View {
    let value: String
    var unit: String?
    var caption: String
    var tint: Color = SweepColor.paper

    @ScaledMetric(relativeTo: .largeTitle) private var valueSize: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(value)
                    .font(SweepFont.mono(size: valueSize, weight: .medium))
                    .sweepNumeric()
                    .foregroundStyle(tint)
                if let unit {
                    Text(unit)
                        .font(SweepFont.mono(.title3, weight: .regular))
                        .foregroundStyle(SweepColor.paperFaint)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(unit.map { "\(value) \($0)" } ?? value)

            Text(caption)
                .sweepAnnotation()
        }
    }
}

/// A ledger row: index, serif title, mono value, hairline underneath.
struct LedgerRow: View {
    let index: String
    let title: String
    var detail: String
    var tint: Color = SweepColor.paperFaint
    var showsRule: Bool = true

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.x3) {
            if !index.isEmpty {
                Text(index)
                    .font(SweepFont.mono(.caption2, weight: .medium))
                    .foregroundStyle(SweepColor.paperFaint)
                    .frame(width: 18, alignment: .leading)
            }

            Text(title)
                .font(SweepFont.serif(.body))
                .foregroundStyle(SweepColor.paper)

            Spacer(minLength: Space.x2)

            Text(detail)
                .font(SweepFont.mono(.caption, weight: .medium))
                .foregroundStyle(tint)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, Space.x3)
        .overlay(alignment: .bottom) {
            if showsRule {
                Hairline(color: SweepColor.hairlineSoft)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title). \(detail)")
    }
}


/// The shared top rail: mark, wordmark, destination, and an optional tool.
struct PageRail: View {
    let title: String
    var refreshLabel: String?
    var onRefresh: (() -> Void)?

    var body: some View {
        HStack(spacing: Space.x2) {
            SweepMark(size: 19)
            Text("Sweep")
                .sweepAnnotation(SweepColor.paperDim)
            Rectangle()
                .fill(SweepColor.hairline)
                .frame(width: 22, height: 0.75)
            Text(title)
                .sweepAnnotation()

            Spacer(minLength: Space.x2)

            if let onRefresh {
                SweepIconButton(
                    systemName: "arrow.clockwise",
                    label: refreshLabel ?? "Refresh"
                ) {
                    onRefresh()
                }
            }
        }
    }
}
