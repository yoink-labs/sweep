import Foundation

/// A byte count split into a display value and its unit, so views can set the
/// number large and the unit small without guessing at string widths.
struct ByteParts: Equatable, Sendable {
    var value: String
    var unit: String
    var isUnknown: Bool

    var combined: String {
        unit.isEmpty ? value : "\(value) \(unit)"
    }

    static let unknown = ByteParts(value: "—", unit: "", isUnknown: true)
    static let zero = ByteParts(value: "0", unit: "B", isUnknown: false)
}

enum ByteFormat {
    private static let units = ["B", "KB", "MB", "GB", "TB"]

    /// Decimal units, matching how iOS reports storage.
    static func parts(_ bytes: Int64?) -> ByteParts {
        guard let bytes else { return .unknown }
        let clamped = max(0, bytes)
        guard clamped > 0 else { return .zero }

        var value = Double(clamped)
        var unitIndex = 0
        while value >= 1000, unitIndex < units.count - 1 {
            value /= 1000
            unitIndex += 1
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = .current
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = unitIndex <= 1 ? 0 : (value >= 100 ? 0 : 1)
        formatter.minimumFractionDigits = 0

        let number = formatter.string(from: value as NSNumber) ?? "0"
        return ByteParts(value: number, unit: units[unitIndex], isUnknown: false)
    }

    static func string(_ bytes: Int64?) -> String {
        parts(bytes).combined
    }

    /// Full unit names for VoiceOver: "62.4 gigabytes".
    static func spoken(_ bytes: Int64?) -> String {
        guard let bytes else { return "unknown" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .decimal
        formatter.allowedUnits = [.useAll]
        formatter.includesUnit = true
        return formatter.string(fromByteCount: bytes)
    }

    static func fraction(_ part: Int64, of total: Int64) -> Double {
        guard total > 0 else { return 0 }
        return min(max(Double(part) / Double(total), 0), 1)
    }
}
