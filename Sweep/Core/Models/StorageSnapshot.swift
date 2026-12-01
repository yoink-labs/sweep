import Foundation

/// A reading from the device's storage volume. Only ever real values, read
/// from the file system; when the reading fails the app says so.
struct StorageSnapshot: Equatable, Sendable {
    var totalBytes: Int64
    var availableBytes: Int64
    var capturedAt: Date
    var isAvailable: Bool

    static let unavailable = StorageSnapshot(
        totalBytes: 0,
        availableBytes: 0,
        capturedAt: .distantPast,
        isAvailable: false
    )

    var usedBytes: Int64 {
        max(0, totalBytes - availableBytes)
    }

    var usedFraction: Double {
        ByteFormat.fraction(usedBytes, of: totalBytes)
    }

    var freeFraction: Double {
        totalBytes > 0 ? 1 - usedFraction : 0
    }

    /// How much room is left before the device is effectively full. Uses the
    /// same reading iOS gives apps for "space you can still use".
    var freeBytes: Int64 {
        max(0, availableBytes)
    }
}

@MainActor
protocol DeviceStorageProviding {
    func snapshot() -> StorageSnapshot
}

struct DeviceStorageService: DeviceStorageProviding {
    func snapshot() -> StorageSnapshot {
        let home = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
        ]

        guard let values = try? home.resourceValues(forKeys: keys) else {
            return .unavailable
        }

        let total = Int64(values.volumeTotalCapacity ?? 0)
        let available = values.volumeAvailableCapacityForImportantUsage
            ?? Int64(values.volumeAvailableCapacity ?? 0)

        guard total > 0 else { return .unavailable }

        return StorageSnapshot(
            totalBytes: total,
            availableBytes: max(0, available),
            capturedAt: .now,
            isAvailable: true
        )
    }
}
