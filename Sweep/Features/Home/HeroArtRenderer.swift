import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

/// What the phone's own screen shows: one ring and one number.
struct HeroReadout: Equatable {
    var fraction: Double
    var parts: ByteParts
    var label: String
    var ringColor: Color

    static func storage(_ storage: StorageSnapshot) -> HeroReadout {
        HeroReadout(
            fraction: storage.isAvailable ? storage.usedFraction : 0,
            parts: ByteFormat.parts(storage.isAvailable ? storage.freeBytes : nil),
            label: "free",
            ringColor: SweepColor.cyan
        )
    }

    static func scanning(_ fraction: Double) -> HeroReadout {
        let percent = Int((min(1, max(0, fraction)) * 100).rounded())
        return HeroReadout(
            fraction: Double(percent) / 100,
            parts: ByteParts(value: "\(percent)", unit: "%", isUnknown: false),
            label: "scanning",
            ringColor: SweepColor.cyan
        )
    }

    static func found(_ bytes: Int64, storage: StorageSnapshot) -> HeroReadout {
        HeroReadout(
            fraction: storage.totalBytes > 0 ? max(0.02, ByteFormat.fraction(bytes, of: storage.totalBytes)) : 0,
            parts: ByteFormat.parts(bytes),
            label: "to review",
            ringColor: SweepColor.vermilion
        )
    }

    var key: String { "\(fraction)-\(parts.combined)-\(label)" }
}

/// Draws the textures used by the 3D plate: the phone's readout screen, the
/// cyanotype photographs peeling out of it, and the luminous rim around the
/// chassis. All of it is generated, so there is no asset pipeline.
enum HeroArtRenderer {
    static func screen(
        readout: HeroReadout,
        size: CGSize,
        cutout: DeviceProfile.Cutout,
        showsHinge: Bool,
        hingeIsVertical: Bool
    ) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            let width = size.width
            let height = size.height

            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor(hex: 0x0A2538).cgColor,
                    UIColor(hex: 0x061420).cgColor,
                    UIColor(hex: 0x030A12).cgColor,
                ] as CFArray,
                locations: [0, 0.5, 1]
            )!
            cg.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: width, y: height),
                options: []
            )

            drawCutout(cutout, in: cg, size: size)

            // A large instrument gauge. The ring, the number and one label are
            // the whole reading, so it stays legible on the 3D phone.
            let center = CGPoint(x: width / 2, y: height * 0.54)
            let radius = min(width, height) * 0.33
            let typeScale = radius / 185
            let trackWidth = max(10, radius * 0.14)

            for index in 0..<60 {
                let angle = CGFloat(index) / 60 * 2 * .pi
                let inner = radius + radius * 0.23
                let outer = inner + (index.isMultiple(of: 5) ? radius * 0.15 : radius * 0.075)
                cg.setStrokeColor(UIColor(hex: 0xEFE6D3, alpha: index.isMultiple(of: 5) ? 0.28 : 0.12).cgColor)
                cg.setLineWidth(index.isMultiple(of: 5) ? 2 : 1.2)
                cg.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
                cg.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
                cg.strokePath()
            }

            cg.setLineWidth(trackWidth)
            cg.setLineCap(.round)
            cg.setStrokeColor(UIColor(hex: 0xEFE6D3, alpha: 0.09).cgColor)
            cg.addArc(center: center, radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: false)
            cg.strokePath()

            let ringColor = UIColor(readout.ringColor)
            if readout.fraction > 0 {
                let start = -CGFloat.pi / 2
                let end = start + CGFloat(min(1, readout.fraction)) * 2 * .pi
                cg.saveGState()
                cg.setShadow(offset: .zero, blur: 22, color: ringColor.withAlphaComponent(0.55).cgColor)
                cg.setLineWidth(trackWidth)
                cg.setLineCap(.round)
                cg.setStrokeColor(ringColor.cgColor)
                cg.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
                cg.strokePath()
                cg.restoreGState()

                let head = CGPoint(x: center.x + radius * cos(end), y: center.y + radius * sin(end))
                cg.setFillColor(UIColor(hex: 0xFF5C3A).cgColor)
                cg.fillEllipse(in: CGRect(x: head.x - 7, y: head.y - 7, width: 14, height: 14))
            }

            let parts = readout.parts
            let valueFont = monoFont(size: 104 * typeScale, weight: .medium)
            let unitFont = monoFont(size: 34 * typeScale, weight: .regular)
            let valueString = NSAttributedString(
                string: parts.value,
                attributes: [.font: valueFont, .foregroundColor: UIColor(hex: 0xEFE6D3)]
            )
            let unitString = NSAttributedString(
                string: parts.unit,
                attributes: [.font: unitFont, .foregroundColor: UIColor(hex: 0xEFE6D3, alpha: 0.50)]
            )

            let valueSize = valueString.size()
            let unitSize = unitString.size()
            let totalWidth = valueSize.width + 8 + unitSize.width
            let baseline = center.y + valueSize.height / 2 - radius * 0.17
            valueString.draw(at: CGPoint(x: center.x - totalWidth / 2, y: baseline - valueSize.height))
            unitString.draw(at: CGPoint(x: center.x - totalWidth / 2 + valueSize.width + 8, y: baseline - unitSize.height))

            drawCentred(
                readout.label,
                in: cg,
                y: baseline + radius * 0.17,
                font: monoFont(size: 28 * typeScale, weight: .medium),
                color: ringColor,
                tracking: 1.5 * typeScale,
                width: width
            )

            // A foldable's crease, kept faint enough not to cut the reading.
            if showsHinge {
                cg.setFillColor(UIColor(hex: 0xEFE6D3, alpha: 0.045).cgColor)
                if hingeIsVertical {
                    cg.fill(CGRect(x: width / 2 - 0.5, y: 0, width: 1, height: height))
                } else {
                    cg.fill(CGRect(x: 0, y: height / 2 - 0.5, width: width, height: 1))
                }
            }

            drawSheen(in: cg, size: size)
        }
    }

    private static func drawCutout(_ cutout: DeviceProfile.Cutout, in cg: CGContext, size: CGSize) {
        let width = size.width

        switch cutout {
        case .island:
            let rect = CGRect(
                x: width / 2 - width * 0.115,
                y: width * 0.045,
                width: width * 0.23,
                height: width * 0.058
            )
            cg.setFillColor(UIColor.black.withAlphaComponent(0.92).cgColor)
            cg.addPath(CGPath(
                roundedRect: rect,
                cornerWidth: rect.height / 2,
                cornerHeight: rect.height / 2,
                transform: nil
            ))
            cg.fillPath()

        case .notch:
            let rect = CGRect(
                x: width / 2 - width * 0.19,
                y: -width * 0.03,
                width: width * 0.38,
                height: width * 0.09
            )
            cg.setFillColor(UIColor.black.withAlphaComponent(0.92).cgColor)
            cg.addPath(CGPath(
                roundedRect: rect,
                cornerWidth: width * 0.045,
                cornerHeight: width * 0.045,
                transform: nil
            ))
            cg.fillPath()

        case .corner:
            let radius = width * 0.034
            let center = CGPoint(x: width * 0.845, y: width * 0.083)
            cg.setFillColor(UIColor.black.withAlphaComponent(0.92).cgColor)
            cg.fillEllipse(in: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
            cg.setStrokeColor(UIColor(hex: 0xEFE6D3, alpha: 0.12).cgColor)
            cg.setLineWidth(1)
            cg.strokeEllipse(in: CGRect(
                x: center.x - radius - 1,
                y: center.y - radius - 1,
                width: radius * 2 + 2,
                height: radius * 2 + 2
            ))

        case .none:
            break
        }
    }

    // MARK: Cyanotype photographs

    static func photograph(index: Int, size: CGSize = CGSize(width: 420, height: 540)) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            let width = size.width
            let height = size.height

            let palettes: [[UInt32]] = [
                [0x061C2E, 0x1E6C86, 0xB7EEFF, 0x03101C],
                [0x0A2233, 0x7E8C8E, 0xEFE6D3, 0x061420],
                [0x120E0A, 0x7A4A2A, 0xFFC46B, 0x1A0D06],
            ]
            let palette = palettes[index % palettes.count]
            let horizon = height * [0.62, 0.48, 0.68][index % 3]

            let sky = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor(hex: palette[0]).cgColor,
                    UIColor(hex: palette[1]).cgColor,
                    UIColor(hex: palette[2], alpha: 0.65).cgColor,
                ] as CFArray,
                locations: [0, 0.7, 1]
            )!
            cg.drawLinearGradient(
                sky,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: horizon),
                options: []
            )

            // Sun and its halo.
            let sunX = width * [0.64, 0.36, 0.55][index % 3]
            let sunY = horizon - [52, 96, 38][index % 3]
            let halo = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor(hex: palette[2], alpha: 0.9).cgColor,
                    UIColor(hex: palette[2], alpha: 0).cgColor,
                ] as CFArray,
                locations: [0, 1]
            )!
            cg.drawRadialGradient(
                halo,
                startCenter: CGPoint(x: sunX, y: sunY),
                startRadius: 0,
                endCenter: CGPoint(x: sunX, y: sunY),
                endRadius: width * 0.5,
                options: []
            )
            cg.setFillColor(UIColor(hex: palette[2], alpha: 0.85).cgColor)
            cg.fillEllipse(in: CGRect(x: sunX - 13, y: sunY - 13, width: 26, height: 26))

            // A soft dune or land mass on the horizon.
            let land = CGMutablePath()
            land.move(to: CGPoint(x: 0, y: horizon + 18))
            land.addCurve(
                to: CGPoint(x: width, y: horizon + 6),
                control1: CGPoint(x: width * 0.3, y: horizon - 26),
                control2: CGPoint(x: width * 0.68, y: horizon + 34)
            )
            land.addLine(to: CGPoint(x: width, y: height))
            land.addLine(to: CGPoint(x: 0, y: height))
            land.closeSubpath()
            cg.addPath(land)
            cg.setFillColor(UIColor(hex: palette[3]).cgColor)
            cg.fillPath()

            // Horizon hairline.
            cg.setStrokeColor(UIColor(hex: 0xEFE6D3, alpha: 0.28).cgColor)
            cg.setLineWidth(1)
            cg.move(to: CGPoint(x: 0, y: horizon))
            cg.addLine(to: CGPoint(x: width, y: horizon))
            cg.strokePath()

            for _ in 0..<760 {
                let x = CGFloat.random(in: 0..<width)
                let y = CGFloat.random(in: 0..<height)
                cg.setFillColor(UIColor.white.withAlphaComponent(CGFloat.random(in: 0.012...0.05)).cgColor)
                cg.fill(CGRect(x: x, y: y, width: 1, height: 1))
            }

            cg.setStrokeColor(UIColor(hex: 0xEFE6D3, alpha: 0.55).cgColor)
            cg.setLineWidth(3)
            cg.stroke(CGRect(x: 1.5, y: 1.5, width: width - 3, height: height - 3))
        }
    }

    // MARK: Rim

    static func rim(size: CGSize, corner: CGFloat, showsHinge: Bool, hingeIsVertical: Bool) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            let rect = CGRect(x: 8, y: 8, width: size.width - 16, height: size.height - 16)
            let path = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)

            cg.saveGState()
            cg.setShadow(offset: .zero, blur: 9, color: UIColor(hex: 0x9BE8FF, alpha: 0.42).cgColor)
            cg.setStrokeColor(UIColor(hex: 0x9BE8FF, alpha: 0.72).cgColor)
            cg.setLineWidth(3)
            cg.addPath(path)
            cg.strokePath()
            cg.restoreGState()

            cg.setStrokeColor(UIColor(hex: 0xEFE6D3, alpha: 0.22).cgColor)
            cg.setLineWidth(1.25)
            cg.addPath(path)
            cg.strokePath()

            // A break in the rim at the top and bottom edge, and a small pin:
            // the hinge, without drawing a line across the screen.
            if showsHinge {
                let gapWidth = size.width * 0.055
                if hingeIsVertical {
                    for y in [CGFloat(0), size.height - 16] {
                        cg.setFillColor(UIColor(hex: 0x061420).cgColor)
                        cg.fill(CGRect(x: size.width / 2 - gapWidth / 2, y: y, width: gapWidth, height: 16))
                        cg.setFillColor(UIColor(hex: 0xEFE6D3, alpha: 0.34).cgColor)
                        cg.fill(CGRect(
                            x: size.width / 2 - gapWidth * 0.42,
                            y: y + 8,
                            width: gapWidth * 0.84,
                            height: 1.25
                        ))
                    }
                } else {
                    for x in [CGFloat(0), size.width - 16] {
                        cg.setFillColor(UIColor(hex: 0x061420).cgColor)
                        cg.fill(CGRect(x: x, y: size.height / 2 - gapWidth / 2, width: 16, height: gapWidth))
                        cg.setFillColor(UIColor(hex: 0xEFE6D3, alpha: 0.34).cgColor)
                        cg.fill(CGRect(
                            x: x + 8,
                            y: size.height / 2 - gapWidth * 0.42,
                            width: 1.25,
                            height: gapWidth * 0.84
                        ))
                    }
                }
            }
        }
    }

    // MARK: Helpers

    private static func drawSheen(in cg: CGContext, size: CGSize) {
        let colors = [
            UIColor.white.withAlphaComponent(0).cgColor,
            UIColor.white.withAlphaComponent(0.05).cgColor,
            UIColor.white.withAlphaComponent(0).cgColor,
        ] as CFArray
        let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors,
            locations: [0, 0.5, 1]
        )!
        cg.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: size.height * 0.2),
            end: CGPoint(x: size.width, y: size.height * 0.76),
            options: []
        )
    }

    private static func monoFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.monospacedSystemFont(ofSize: size, weight: weight)
        return base
    }

    private static func drawText(
        _ text: String,
        in cg: CGContext,
        at point: CGPoint,
        font: UIFont,
        color: UIColor,
        tracking: CGFloat,
        alignment: NSTextAlignment = .left
    ) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        let attributed = NSAttributedString(
            string: text,
            attributes: [
                .font: font,
                .foregroundColor: color,
                .kern: tracking,
                .paragraphStyle: paragraph,
            ]
        )
        attributed.draw(at: point)
    }

    private static func drawCentred(
        _ text: String,
        in cg: CGContext,
        y: CGFloat,
        font: UIFont,
        color: UIColor,
        tracking: CGFloat,
        width: CGFloat
    ) {
        let attributed = NSAttributedString(
            string: text,
            attributes: [.font: font, .foregroundColor: color, .kern: tracking]
        )
        let textSize = attributed.size()
        attributed.draw(at: CGPoint(x: (width - textSize.width) / 2, y: y))
    }
}
