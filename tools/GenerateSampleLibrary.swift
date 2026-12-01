#!/usr/bin/env swift
//
//  GenerateSampleLibrary.swift
//  Draws a small set of fixture photographs for the simulator library:
//  two identical frames, a few near-identical ones, a tall screenshot-like
//  capture, and a deliberately soft frame. No real people, no real photos.
//
//  Usage: swift tools/GenerateSampleLibrary.swift [output-directory]
//

import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

let outputDirectory = URL(
    fileURLWithPath: CommandLine.arguments.count > 1
        ? CommandLine.arguments[1]
        : ".build/sample-library",
    isDirectory: true
)
try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

let space = CGColorSpaceCreateDeviceRGB()

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func makeContext(width: Int, height: Int) -> CGContext {
    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fatalError("Could not create a bitmap context")
    }
    return context
}

func write(_ image: CGImage, named name: String, quality: CGFloat = 0.9) throws {
    let url = outputDirectory.appendingPathComponent(name)
    guard let destination = CGImageDestinationCreateWithURL(
        url as CFURL,
        UTType.jpeg.identifier as CFString,
        1,
        nil
    ) else {
        fatalError("Could not create an image destination")
    }
    CGImageDestinationAddImage(
        destination,
        image,
        [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary
    )
    guard CGImageDestinationFinalize(destination) else {
        fatalError("Could not write \(name)")
    }
    print("Wrote \(url.path)")
}

// MARK: Scene painters

/// A wide dune at blue hour. `sun` and `horizon` shift between variants so the
/// frames are genuinely similar rather than identical.
func drawDune(sun: CGPoint, horizon: CGFloat, warm: Bool, into cg: CGContext, size: CGSize) {
    let sky = CGGradient(
        colorsSpace: space,
        colors: [
            color(warm ? 0x1E1720 : 0x061C2E),
            color(warm ? 0x6B3B2A : 0x1E6C86),
            color(0xB7EEFF, 0.75),
        ] as CFArray,
        locations: [0, 0.55, 1]
    )!
    cg.drawLinearGradient(
        sky,
        start: .zero,
        end: CGPoint(x: 0, y: size.height * horizon),
        options: []
    )

    let halo = CGGradient(
        colorsSpace: space,
        colors: [color(0xFFC46B, 0.9), color(0xFFC46B, 0)] as CFArray,
        locations: [0, 1]
    )!
    cg.drawRadialGradient(
        halo,
        startCenter: sun,
        startRadius: 0,
        endCenter: sun,
        endRadius: size.width * 0.42,
        options: []
    )
    cg.setFillColor(color(0xFFF0D2, 0.95))
    cg.fillEllipse(in: CGRect(x: sun.x - 34, y: sun.y - 34, width: 68, height: 68))

    let land = CGMutablePath()
    land.move(to: CGPoint(x: 0, y: size.height * horizon + 24))
    land.addCurve(
        to: CGPoint(x: size.width, y: size.height * horizon),
        control1: CGPoint(x: size.width * 0.28, y: size.height * horizon - 90),
        control2: CGPoint(x: size.width * 0.7, y: size.height * horizon + 110)
    )
    land.addLine(to: CGPoint(x: size.width, y: 0))
    land.addLine(to: CGPoint(x: 0, y: 0))
    land.closeSubpath()
    cg.addPath(land)
    cg.setFillColor(color(0x03101C))
    cg.fillPath()

    cg.setStrokeColor(color(0xEFE6D3, 0.3))
    cg.setLineWidth(1.5)
    cg.move(to: CGPoint(x: 0, y: size.height * horizon))
    cg.addLine(to: CGPoint(x: size.width, y: size.height * horizon))
    cg.strokePath()
}

func drawCoast(offset: CGFloat, into cg: CGContext, size: CGSize) {
    let sky = CGGradient(
        colorsSpace: space,
        colors: [color(0x0A2233), color(0x7E8C8E), color(0xEFE6D3, 0.85)] as CFArray,
        locations: [0, 0.6, 1]
    )!
    cg.drawLinearGradient(
        sky,
        start: .zero,
        end: CGPoint(x: 0, y: size.height * 0.58),
        options: []
    )

    cg.setFillColor(color(0x03101C))
    cg.fill(CGRect(x: 0, y: 0, width: size.width, height: size.height * 0.42))

    for index in 0..<5 {
        let y = size.height * (0.2 + CGFloat(index) * 0.05)
        let width = size.width * (0.7 - CGFloat(index) * 0.1)
        cg.setFillColor(color(0xEFE6D3, 0.10 + CGFloat(index) * 0.03))
        cg.fill(CGRect(x: (size.width - width) / 2 + offset, y: y, width: width, height: 2))
    }
}

func drawScreenshot(into cg: CGContext, size: CGSize) {
    cg.setFillColor(color(0x061420))
    cg.fill(CGRect(origin: .zero, size: size))

    cg.setFillColor(color(0xEFE6D3, 0.9))
    cg.fill(CGRect(x: 80, y: size.height - 220, width: size.width - 160, height: 44))
    cg.setFillColor(color(0xEFE6D3, 0.4))
    cg.fill(CGRect(x: 80, y: size.height - 300, width: size.width - 260, height: 20))

    for row in 0..<7 {
        let y = size.height - 500 - CGFloat(row) * 210
        cg.setFillColor(color(0x0B2A40))
        cg.fill(CGRect(x: 80, y: y, width: size.width - 160, height: 160))
        cg.setFillColor(color(0x9BE8FF, 0.25))
        cg.fill(CGRect(x: 110, y: y + 110, width: 220, height: 18))
        cg.setFillColor(color(0xEFE6D3, 0.18))
        cg.fill(CGRect(x: 110, y: y + 70, width: 400, height: 12))
    }
}

func grain(_ cg: CGContext, size: CGSize, count: Int = 1200) {
    for _ in 0..<count {
        let x = CGFloat.random(in: 0..<size.width)
        let y = CGFloat.random(in: 0..<size.height)
        cg.setFillColor(CGColor(gray: 1, alpha: CGFloat.random(in: 0.01...0.05)))
        cg.fill(CGRect(x: x, y: y, width: 1, height: 1))
    }
}

// MARK: Frames

let portrait = CGSize(width: 1200, height: 1600)

func makeDune(sun: CGPoint, horizon: CGFloat, warm: Bool) -> CGImage {
    let cg = makeContext(width: Int(portrait.width), height: Int(portrait.height))
    drawDune(sun: sun, horizon: horizon, warm: warm, into: cg, size: portrait)
    grain(cg, size: portrait)
    return cg.makeImage()!
}

let duneA = makeDune(sun: CGPoint(x: 780, y: 700), horizon: 0.46, warm: false)
try write(duneA, named: "dune-a.jpg")
// Byte-identical duplicate: copy the file, which is exactly what a duplicate
// photo is.
try FileManager.default.copyItem(
    at: outputDirectory.appendingPathComponent("dune-a.jpg"),
    to: outputDirectory.appendingPathComponent("dune-a-copy.jpg")
)
print("Wrote duplicate dune-a-copy.jpg")

try write(makeDune(sun: CGPoint(x: 740, y: 720), horizon: 0.47, warm: false), named: "dune-b.jpg")
try write(makeDune(sun: CGPoint(x: 810, y: 690), horizon: 0.45, warm: false), named: "dune-c.jpg")
try write(makeDune(sun: CGPoint(x: 760, y: 760), horizon: 0.50, warm: true), named: "dune-d.jpg")

for (index, offset) in [CGFloat(0), 26, -18].enumerated() {
    let cg = makeContext(width: Int(portrait.width), height: Int(portrait.height))
    drawCoast(offset: offset, into: cg, size: portrait)
    grain(cg, size: portrait)
    try write(cg.makeImage()!, named: "coast-\(index + 1).jpg")
}

do {
    let size = CGSize(width: 1200, height: 2600)
    let cg = makeContext(width: Int(size.width), height: Int(size.height))
    drawScreenshot(into: cg, size: size)
    try write(cg.makeImage()!, named: "screenshot-a.jpg")
}

do {
    let source = CIImage(cgImage: duneA)
    let blurred = source
        .clampedToExtent()
        .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 14])
        .cropped(to: source.extent)
    let context = CIContext()
    guard let image = context.createCGImage(blurred, from: source.extent) else {
        fatalError("Could not blur the fixture")
    }
    try write(image, named: "blurry-a.jpg")
}

print("Sample library generated in \(outputDirectory.path)")
