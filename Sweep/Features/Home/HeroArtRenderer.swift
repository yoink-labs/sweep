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

/// Draws the textures used by the 3D plate: the phone's readout screen, the
/// cyanotype photographs peeling out of it, and the luminous rim around the
/// chassis. All of it is generated, so there is no asset pipeline.
enum HeroArtRenderer {
    static let screenSize = CGSize(width: 560, height: 1160)

    // MARK: Screen

    static func screen(storage: StorageSnapshot, library: LibrarySummary) -> UIImage {
        UIGraphicsImageRenderer(size: screenSize).image { context in
            let cg = context.cgContext
            let width = screenSize.width
            let height = screenSize.height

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

            // Island.
            cg.setFillColor(UIColor.black.withAlphaComponent(0.9).cgColor)
            cg.addPath(CGPath(
                roundedRect: CGRect(x: width / 2 - 64, y: 26, width: 128, height: 32),
                cornerWidth: 16,
                cornerHeight: 16,
                transform: nil
            ))
            cg.fillPath()

            // Header.
            drawText(
                "SWEEP",
                in: cg,
                at: CGPoint(x: 34, y: 82),
                font: monoFont(size: 18, weight: .medium),
                color: UIColor(hex: 0xEFE6D3, alpha: 0.62),
                tracking: 3
            )
            let surveyLabel = NSAttributedString(
                string: "ON-DEVICE SURVEY",
                attributes: [
                    .font: monoFont(size: 14, weight: .medium),
                    .foregroundColor: UIColor(hex: 0xEFE6D3, alpha: 0.36),
                    .kern: 1.4,
                ]
            )
            surveyLabel.draw(at: CGPoint(x: width - 34 - surveyLabel.size().width, y: 82))
            cg.setFillColor(UIColor(hex: 0xEFE6D3, alpha: 0.14).cgColor)
            cg.fill(CGRect(x: 34, y: 112, width: width - 68, height: 1))

            // Gauge.
            let center = CGPoint(x: width / 2, y: 470)
            let radius: CGFloat = 142
            cg.setLineWidth(18)
            cg.setLineCap(.round)
            cg.setStrokeColor(UIColor(hex: 0xEFE6D3, alpha: 0.09).cgColor)
            cg.addArc(center: center, radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: false)
            cg.strokePath()

            if storage.isAvailable, storage.usedFraction > 0 {
                let start = -CGFloat.pi / 2
                let end = start + CGFloat(storage.usedFraction) * 2 * .pi
                cg.saveGState()
                cg.setShadow(offset: .zero, blur: 18, color: UIColor(hex: 0x9BE8FF).withAlphaComponent(0.55).cgColor)
                cg.setLineWidth(18)
                cg.setLineCap(.round)
                cg.setStrokeColor(UIColor(hex: 0x9BE8FF).cgColor)
                cg.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
                cg.strokePath()
                cg.restoreGState()

                let head = CGPoint(x: center.x + radius * cos(end), y: center.y + radius * sin(end))
                cg.setFillColor(UIColor(hex: 0xFF5C3A).cgColor)
                cg.fillEllipse(in: CGRect(x: head.x - 6, y: head.y - 6, width: 12, height: 12))
            }

            let parts = ByteFormat.parts(storage.isAvailable ? storage.freeBytes : nil)
            let valueFont = monoFont(size: 86, weight: .medium)
            let unitFont = monoFont(size: 28, weight: .regular)
            let valueString = NSAttributedString(string: parts.value, attributes: [.font: valueFont, .foregroundColor: UIColor(hex: 0xEFE6D3)])
            let unitString = NSAttributedString(string: parts.unit, attributes: [.font: unitFont, .foregroundColor: UIColor(hex: 0xEFE6D3, alpha: 0.48)])

            let valueSize = valueString.size()
            let unitSize = unitString.size()
            let totalWidth = valueSize.width + 6 + unitSize.width
            let baseline = center.y + valueSize.height / 2 - 14
            valueString.draw(at: CGPoint(x: center.x - totalWidth / 2, y: baseline - valueSize.height))
            unitString.draw(at: CGPoint(x: center.x - totalWidth / 2 + valueSize.width + 6, y: baseline - unitSize.height))

            drawCentred(
                "FREE",
                in: cg,
                y: baseline + 12,
                font: monoFont(size: 15, weight: .medium),
                color: UIColor(hex: 0x9BE8FF),
                tracking: 3,
                width: width
            )

            drawCentred(
                "OF \(ByteFormat.string(storage.isAvailable ? storage.totalBytes : nil).uppercased())",
                in: cg,
                y: center.y + radius + 34,
                font: monoFont(size: 15, weight: .medium),
                color: UIColor(hex: 0xEFE6D3, alpha: 0.40),
                tracking: 1.4,
                width: width
            )

            // Ruler.
            let rulerY: CGFloat = 760
            let rulerWidth: CGFloat = width - 68
            if storage.isAvailable {
                cg.setFillColor(UIColor(hex: 0xEFE6D3, alpha: 0.5).cgColor)
                cg.fill(CGRect(x: 34, y: rulerY - 8, width: rulerWidth * CGFloat(storage.usedFraction), height: 2))
                let markerX = 34 + rulerWidth * CGFloat(storage.usedFraction)
                cg.setFillColor(UIColor(hex: 0xFF5C3A).cgColor)
                cg.fill(CGRect(x: markerX - 1, y: rulerY - 13, width: 2, height: 12))
            }
            for index in 0...40 {
                let x = 34 + rulerWidth * CGFloat(index) / 40
                let isMajor = index.isMultiple(of: 5)
                cg.setFillColor(UIColor(hex: 0xEFE6D3, alpha: isMajor ? 0.32 : 0.14).cgColor)
                cg.fill(CGRect(x: x, y: rulerY, width: 1, height: isMajor ? 7 : 4))
            }

            // Library line.
            let libraryText: String
            if library.access.canRead {
                libraryText = "\(library.photoCount.formatted()) PHOTOS   ·   \(library.videoCount.formatted()) VIDEOS"
            } else {
                libraryText = "LIBRARY NOT SHARED"
            }
            drawCentred(
                libraryText,
                in: cg,
                y: rulerY + 34,
                font: monoFont(size: 15, weight: .medium),
                color: UIColor(hex: 0xEFE6D3, alpha: 0.46),
                tracking: 1.2,
                width: width
            )

            // Footer.
            cg.setFillColor(UIColor(hex: 0xEFE6D3, alpha: 0.12).cgColor)
            cg.fill(CGRect(x: 34, y: height - 110, width: width - 68, height: 1))
            drawCentred(
                "ON THIS IPHONE",
                in: cg,
                y: height - 86,
                font: monoFont(size: 14, weight: .medium),
                color: UIColor(hex: 0xEFE6D3, alpha: 0.34),
                tracking: 2.4,
                width: width
            )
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

    static func rim(size: CGSize = CGSize(width: 620, height: 1260)) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            let rect = CGRect(x: 8, y: 8, width: size.width - 16, height: size.height - 16)
            let path = CGPath(
                roundedRect: rect,
                cornerWidth: 92,
                cornerHeight: 92,
                transform: nil
            )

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
        }
    }

    // MARK: Helpers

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
