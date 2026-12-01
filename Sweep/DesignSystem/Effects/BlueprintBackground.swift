import SwiftUI

/// The page itself: a cyanotype plate. Ink wash, a survey grid, cold light from
/// the top corner, a little warm light from below, and paper grain.
struct BlueprintBackground: View {
    var showsGrid: Bool = true
    var showsWarmth: Bool = true

    var body: some View {
        ZStack {
            SweepGradient.ink

            if showsGrid {
                BlueprintGrid()
                    .opacity(0.9)
            }

            SweepGradient.wash
                .blendMode(.plusLighter)

            if showsWarmth {
                SweepGradient.warmWash
                    .blendMode(.plusLighter)
            }

            GrainOverlay()

            RadialGradient(
                colors: [.clear, SweepColor.inkDeep.opacity(0.72)],
                center: .center,
                startRadius: 200,
                endRadius: 840
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A drafting grid: 32 pt cells, a heavier rule every four.
struct BlueprintGrid: View {
    var body: some View {
        Canvas { context, size in
            let step = LayoutMetrics.gridStep
            var minor = Path()
            var major = Path()

            var index = 0
            var x: CGFloat = 0
            while x <= size.width {
                var line = Path()
                line.move(to: CGPoint(x: x, y: 0))
                line.addLine(to: CGPoint(x: x, y: size.height))
                if index.isMultiple(of: 4) { major.addPath(line) } else { minor.addPath(line) }
                x += step
                index += 1
            }

            index = 0
            var y: CGFloat = 0
            while y <= size.height {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                if index.isMultiple(of: 4) { major.addPath(line) } else { minor.addPath(line) }
                y += step
                index += 1
            }

            context.stroke(minor, with: .color(SweepColor.paper.opacity(0.032)), lineWidth: 0.5)
            context.stroke(major, with: .color(SweepColor.paper.opacity(0.058)), lineWidth: 0.5)
        }
    }
}

/// A tiled paper grain. One small image, generated once, so the ink never
/// looks like flat digital black.
struct GrainOverlay: View {
    var body: some View {
        Image(uiImage: GrainTexture.image)
            .resizable(resizingMode: .tile)
            .opacity(0.5)
            .blendMode(.softLight)
            .allowsHitTesting(false)
    }
}

enum GrainTexture {
    static let image: UIImage = {
        let side = 220
        let size = CGSize(width: side, height: side)
        return UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            for _ in 0..<2600 {
                let x = CGFloat.random(in: 0..<CGFloat(side))
                let y = CGFloat.random(in: 0..<CGFloat(side))
                let alpha = CGFloat.random(in: 0.03...0.14)
                cg.setFillColor(UIColor.white.withAlphaComponent(alpha).cgColor)
                cg.fill(CGRect(x: x, y: y, width: 1, height: 1))
            }
        }
    }()
}
