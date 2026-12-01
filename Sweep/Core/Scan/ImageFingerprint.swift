import CoreGraphics
import Foundation

/// What the scan measures from a small thumbnail: a 64-bit difference hash for
/// matching, and the variance of a Laplacian for sharpness. Pure Core
/// Graphics, so it runs on any thread and is testable with generated images.
///
/// dHash follows Neal Krawetz's "Kind of Like That" description (public
/// domain idea); the Laplacian-variance blur measure is the textbook one
/// (Pech-Pacheco et al., 2000). No code was copied.
struct ImageFingerprint: Equatable, Sendable {
    var hash: UInt64
    /// Higher is sharper. Measured on a 128 px grayscale copy.
    var sharpness: Double
    /// Mean luminance, 0–255. Flat frames (black, white) hash badly; the
    /// grouper ignores them for duplicate matching.
    var meanLuminance: Double
    var contrast: Double

    var isFlat: Bool { contrast < 4 }

    static let sharpnessSide = 128

    init(hash: UInt64, sharpness: Double, meanLuminance: Double = 128, contrast: Double = 40) {
        self.hash = hash
        self.sharpness = sharpness
        self.meanLuminance = meanLuminance
        self.contrast = contrast
    }

    init?(image source: CGImage) {
        // Measure the centre square so a 4:3 thumbnail is not squashed,
        // which would fake sharpness along one axis.
        let side = min(source.width, source.height)
        let crop = CGRect(x: (source.width - side) / 2, y: (source.height - side) / 2, width: side, height: side)
        let image = source.cropping(to: crop) ?? source
        guard let small = Self.grayscale(image, width: 9, height: 8),
              let large = Self.grayscale(image, width: Self.sharpnessSide, height: Self.sharpnessSide)
        else { return nil }

        var hash: UInt64 = 0
        var bit: UInt64 = 1
        for y in 0..<8 {
            for x in 0..<8 {
                if small[y * 9 + x] < small[y * 9 + x + 1] {
                    hash |= bit
                }
                bit <<= 1
            }
        }

        let measureSide = Self.sharpnessSide
        var sum = 0.0
        var sumSquares = 0.0
        var lumSum = 0.0
        var lumSquares = 0.0
        var count = 0.0
        for y in 0..<measureSide {
            for x in 0..<measureSide {
                let value = Double(large[y * measureSide + x])
                lumSum += value
                lumSquares += value * value
            }
        }
        for y in 1..<(measureSide - 1) {
            for x in 1..<(measureSide - 1) {
                let center = Double(large[y * measureSide + x]) * 4
                let neighbours = Double(large[(y - 1) * measureSide + x])
                    + Double(large[(y + 1) * measureSide + x])
                    + Double(large[y * measureSide + x - 1])
                    + Double(large[y * measureSide + x + 1])
                let laplacian = neighbours - center
                sum += laplacian
                sumSquares += laplacian * laplacian
                count += 1
            }
        }
        let mean = sum / count
        let pixels = Double(measureSide * measureSide)
        let lumMean = lumSum / pixels

        self.hash = hash
        self.sharpness = max(0, sumSquares / count - mean * mean)
        self.meanLuminance = lumMean
        self.contrast = sqrt(max(0, lumSquares / pixels - lumMean * lumMean))
    }

    static func distance(_ a: UInt64, _ b: UInt64) -> Int {
        (a ^ b).nonzeroBitCount
    }

    private static func grayscale(_ image: CGImage, width: Int, height: Int) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: width * height)
        let drawn: Bool = pixels.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drawn ? pixels : nil
    }
}
