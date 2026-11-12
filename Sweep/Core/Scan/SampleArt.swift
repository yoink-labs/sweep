#if DEBUG
import UIKit

/// Generated photographs for previews, UI tests and the debug library seeder.
/// Each picture is a function of its seed, so a "copy" is pixel-identical and
/// a "similar" shot differs by a small nudge. Never shipped in Release.
enum SampleArt {
    enum Kind: Equatable {
        case scene(seed: Int, variant: Int = 0)
        case screenshot(seed: Int)
        case blurred(seed: Int)
    }

    static func image(_ kind: Kind, size: CGSize = CGSize(width: 900, height: 1200)) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            let cg = context.cgContext
            switch kind {
            case let .scene(seed, variant):
                drawScene(cg, size: size, seed: seed, variant: variant)
            case let .screenshot(seed):
                drawScreenshot(cg, size: size, seed: seed)
            case let .blurred(seed):
                let tiny = image(.scene(seed: seed), size: CGSize(width: 18, height: 24))
                cg.interpolationQuality = .high
                tiny.draw(in: CGRect(origin: .zero, size: size))
            }
        }
    }

    // MARK: Scenes

    private static let palettes: [[UInt32]] = [
        [0x0B2A40, 0x2E9FC4, 0xB7EEFF, 0x061420],
        [0x1A0D06, 0xB3592B, 0xFFC46B, 0x120A05],
        [0x14122B, 0x6A4FB3, 0xF2B8D8, 0x0B0A18],
        [0x0D2318, 0x3E8B5E, 0xD8F2B0, 0x07140D],
        [0x241016, 0xC23A4B, 0xFFD3A8, 0x12070A],
        [0x0A1E2E, 0x5C7C8C, 0xEFE6D3, 0x05101A],
        [0x2B1E07, 0xC9A227, 0xFFF1B8, 0x150F03],
    ]

    private static func drawScene(_ cg: CGContext, size: CGSize, seed: Int, variant: Int) {
        var rng = SeededRandom(seed: UInt64(seed) &* 2_654_435_761 &+ 7)
        let palette = palettes[abs(seed) % palettes.count]
        let w = size.width, h = size.height
        let nudge = CGFloat(variant) * w * 0.035
        let horizon = h * CGFloat(rng.next(in: 0.48...0.7))

        let sky = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [UIColor(hex: palette[0]).cgColor, UIColor(hex: palette[1]).cgColor, UIColor(hex: palette[2]).cgColor] as CFArray,
            locations: [0, 0.68, 1]
        )!
        cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: horizon), options: [.drawsAfterEndLocation])

        let sun = CGPoint(x: w * CGFloat(rng.next(in: 0.2...0.8)) + nudge, y: horizon - h * CGFloat(rng.next(in: 0.06...0.22)))
        let halo = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [UIColor(hex: palette[2], alpha: 0.95).cgColor, UIColor(hex: palette[2], alpha: 0).cgColor] as CFArray,
            locations: [0, 1]
        )!
        cg.drawRadialGradient(halo, startCenter: sun, startRadius: 0, endCenter: sun, endRadius: w * 0.42, options: [])
        cg.setFillColor(UIColor(hex: palette[2]).cgColor)
        cg.fillEllipse(in: CGRect(x: sun.x - w * 0.045, y: sun.y - w * 0.045, width: w * 0.09, height: w * 0.09))

        // Three ridges, darker as they come forward.
        for layer in 0..<3 {
            let base = horizon + CGFloat(layer) * h * 0.08
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: base))
            var x: CGFloat = 0
            while x < w {
                let step = w * CGFloat(rng.next(in: 0.12...0.26))
                let peak = base - h * CGFloat(rng.next(in: 0.02...0.11)) + (layer == 2 ? nudge * 0.3 : 0)
                path.addQuadCurve(to: CGPoint(x: min(w, x + step), y: base + h * 0.01), control: CGPoint(x: x + step / 2, y: peak))
                x += step
            }
            path.addLine(to: CGPoint(x: w, y: h))
            path.addLine(to: CGPoint(x: 0, y: h))
            path.closeSubpath()
            let alpha = 0.55 + Double(layer) * 0.22
            cg.setFillColor(UIColor(hex: palette[3], alpha: alpha).cgColor)
            cg.addPath(path)
            cg.fillPath()
        }

        // Grain gives the sharpness measure something real to read.
        for _ in 0..<Int(w * h / 900) {
            let x = CGFloat(rng.next(in: 0...1)) * w
            let y = CGFloat(rng.next(in: 0...1)) * h
            cg.setFillColor(UIColor.white.withAlphaComponent(CGFloat(rng.next(in: 0.02...0.09))).cgColor)
            cg.fill(CGRect(x: x, y: y, width: 2, height: 2))
        }
    }

    private static func drawScreenshot(_ cg: CGContext, size: CGSize, seed: Int) {
        var rng = SeededRandom(seed: UInt64(seed) &+ 991)
        let w = size.width, h = size.height
        let palette = palettes[abs(seed) % palettes.count]
        cg.setFillColor(UIColor(hex: 0xF4F1EA).cgColor)
        cg.fill(CGRect(origin: .zero, size: size))
        cg.setFillColor(UIColor(hex: palette[1]).cgColor)
        cg.fill(CGRect(x: 0, y: 0, width: w, height: h * 0.11))

        var y = h * 0.15
        while y < h * 0.9 {
            let rowHeight = h * CGFloat(rng.next(in: 0.05...0.09))
            cg.setFillColor(UIColor(hex: palette[2], alpha: 0.9).cgColor)
            cg.fillEllipse(in: CGRect(x: w * 0.06, y: y, width: rowHeight * 0.8, height: rowHeight * 0.8))
            cg.setFillColor(UIColor(hex: 0x1B1B1F, alpha: 0.82).cgColor)
            cg.fill(CGRect(x: w * 0.06 + rowHeight, y: y + rowHeight * 0.1, width: w * CGFloat(rng.next(in: 0.35...0.7)), height: rowHeight * 0.18))
            cg.setFillColor(UIColor(hex: 0x1B1B1F, alpha: 0.35).cgColor)
            cg.fill(CGRect(x: w * 0.06 + rowHeight, y: y + rowHeight * 0.45, width: w * CGFloat(rng.next(in: 0.25...0.6)), height: rowHeight * 0.14))
            y += rowHeight + h * 0.025
        }
    }
}

/// SplitMix64: tiny, deterministic, good enough for drawing.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func next(in range: ClosedRange<Double>) -> Double {
        let unit = Double(nextUInt64() >> 11) / Double(1 << 53)
        return range.lowerBound + unit * (range.upperBound - range.lowerBound)
    }
}
#endif
