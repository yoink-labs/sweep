#!/usr/bin/env swift
//
//  GenerateAppIcon.swift
//  Draws the Sweep app icon (1024×1024) with Core Graphics.
//
//  Usage: swift tools/GenerateAppIcon.swift
//

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let side: CGFloat = 1024
let space = CGColorSpaceCreateDeviceRGB()

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

guard let context = CGContext(
    data: nil,
    width: Int(side),
    height: Int(side),
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Could not create a bitmap context")
}

// Ink plate.
let base = CGGradient(
    colorsSpace: space,
    colors: [color(0x0A2538), color(0x061420), color(0x030A12)] as CFArray,
    locations: [0, 0.6, 1]
)!
context.drawLinearGradient(
    base,
    start: CGPoint(x: 180, y: 1024),
    end: CGPoint(x: 900, y: 0),
    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
)

func glow(center: CGPoint, radius: CGFloat, hex: UInt32, alpha: CGFloat) {
    let gradient = CGGradient(
        colorsSpace: space,
        colors: [color(hex, alpha), color(hex, 0)] as CFArray,
        locations: [0, 1]
    )!
    context.drawRadialGradient(
        gradient,
        startCenter: center,
        startRadius: 0,
        endCenter: center,
        endRadius: radius,
        options: [.drawsAfterEndLocation]
    )
}

glow(center: CGPoint(x: 780, y: 800), radius: 640, hex: 0x9BE8FF, alpha: 0.20)
glow(center: CGPoint(x: 250, y: 170), radius: 500, hex: 0xFF5C3A, alpha: 0.10)

// Survey grid.
context.setLineWidth(1)
context.setStrokeColor(color(0xEFE6D3, 0.05))
for index in 0...8 {
    let value = CGFloat(index) * 128
    context.move(to: CGPoint(x: value, y: 0))
    context.addLine(to: CGPoint(x: value, y: side))
    context.move(to: CGPoint(x: 0, y: value))
    context.addLine(to: CGPoint(x: side, y: value))
}
context.strokePath()

// Registration ticks at the corners.
context.setLineWidth(3)
context.setStrokeColor(color(0xEFE6D3, 0.16))
let corners: [CGPoint] = [
    CGPoint(x: 74, y: 74),
    CGPoint(x: 950, y: 74),
    CGPoint(x: 74, y: 950),
    CGPoint(x: 950, y: 950),
]
for corner in corners {
    context.move(to: CGPoint(x: corner.x - 22, y: corner.y))
    context.addLine(to: CGPoint(x: corner.x + 22, y: corner.y))
    context.move(to: CGPoint(x: corner.x, y: corner.y - 22))
    context.addLine(to: CGPoint(x: corner.x, y: corner.y + 22))
}
context.strokePath()

// The reticle.
let center = CGPoint(x: 512, y: 512)
let radius: CGFloat = 300

context.setLineWidth(2)
context.setStrokeColor(color(0xEFE6D3, 0.16))
context.addArc(center: center, radius: radius + 28, startAngle: 0, endAngle: 2 * .pi, clockwise: false)
context.strokePath()

context.setLineWidth(1.5)
context.setStrokeColor(color(0x9BE8FF, 0.22))
context.move(to: CGPoint(x: center.x - radius - 64, y: center.y))
context.addLine(to: CGPoint(x: center.x - radius - 8, y: center.y))
context.move(to: CGPoint(x: center.x + radius + 8, y: center.y))
context.addLine(to: CGPoint(x: center.x + radius + 64, y: center.y))
context.move(to: CGPoint(x: center.x, y: center.y - radius - 64))
context.addLine(to: CGPoint(x: center.x, y: center.y - radius - 8))
context.move(to: CGPoint(x: center.x, y: center.y + radius + 8))
context.addLine(to: CGPoint(x: center.x, y: center.y + radius + 64))
context.strokePath()

// The sweep: a thick open arc, paper through cyan.
let lineWidth: CGFloat = 96
let startAngle = 212 * CGFloat.pi / 180
let endAngle = 42 * CGFloat.pi / 180

context.saveGState()
context.setLineWidth(lineWidth)
context.setLineCap(.round)
context.addArc(
    center: center,
    radius: radius,
    startAngle: startAngle,
    endAngle: endAngle,
    clockwise: false
)
context.replacePathWithStrokedPath()
context.clip()
let arcGradient = CGGradient(
    colorsSpace: space,
    colors: [
        color(0xEFE6D3, 0.55),
        color(0xEFE6D3),
        color(0x9BE8FF),
    ] as CFArray,
    locations: [0, 0.45, 1]
)!
context.drawLinearGradient(
    arcGradient,
    start: CGPoint(x: 260, y: 260),
    end: CGPoint(x: 780, y: 800),
    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
)
context.restoreGState()

// The cleared path: a faint ghost of the arc the sweep has passed.
context.saveGState()
context.setLineWidth(4)
context.setLineCap(.round)
context.setStrokeColor(color(0xEFE6D3, 0.16))
context.setLineDash(phase: 0, lengths: [4, 22])
context.addArc(
    center: center,
    radius: radius,
    startAngle: endAngle + 0.06,
    endAngle: startAngle - 0.03,
    clockwise: false
)
context.strokePath()
context.restoreGState()

// Warm head, just past the end of the stroke.
let headAngle = 64 * CGFloat.pi / 180
let headCenter = CGPoint(
    x: center.x + radius * cos(headAngle),
    y: center.y + radius * sin(headAngle)
)
glow(center: headCenter, radius: 120, hex: 0xFF5C3A, alpha: 0.35)
context.setFillColor(color(0x061420))
context.fillEllipse(in: CGRect(x: headCenter.x - 40, y: headCenter.y - 40, width: 80, height: 80))
context.setFillColor(color(0xFF5C3A))
context.fillEllipse(in: CGRect(x: headCenter.x - 32, y: headCenter.y - 32, width: 64, height: 64))
context.setFillColor(color(0xFFE7D6))
context.fillEllipse(in: CGRect(x: headCenter.x - 10, y: headCenter.y - 10, width: 20, height: 20))

guard let image = context.makeImage() else {
    fatalError("Could not render the icon")
}

let output = URL(fileURLWithPath: "Sweep/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")
try FileManager.default.createDirectory(
    at: output.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
guard let destination = CGImageDestinationCreateWithURL(
    output as CFURL,
    UTType.png.identifier as CFString,
    1,
    nil
) else {
    fatalError("Could not create the image destination")
}
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else {
    fatalError("Could not write the icon")
}
print("Wrote \(output.path)")
