import Testing
@testable import Sweep

struct ByteFormatTests {
    @Test func unknownBytesAreNotZero() {
        let parts = ByteFormat.parts(nil)
        #expect(parts.isUnknown)
        #expect(parts.value == "—")
        #expect(parts.unit.isEmpty)
    }

    @Test func zeroIsZeroBytes() {
        let parts = ByteFormat.parts(0)
        #expect(!parts.isUnknown)
        #expect(parts.value == "0")
        #expect(parts.unit == "B")
    }

    @Test func usesDecimalUnits() {
        #expect(ByteFormat.parts(999).combined == "999 B")
        #expect(ByteFormat.parts(1_000).combined == "1 KB")
        #expect(ByteFormat.parts(1_500_000).combined == "1.5 MB")
        #expect(ByteFormat.parts(13_900_000_000).combined == "13.9 GB")
    }

    @Test func dropsDecimalsForLargeValues() {
        #expect(ByteFormat.parts(128_000_000_000).combined == "128 GB")
    }

    @Test func fractionClamps() {
        #expect(ByteFormat.fraction(50, of: 100) == 0.5)
        #expect(ByteFormat.fraction(-10, of: 100) == 0)
        #expect(ByteFormat.fraction(200, of: 100) == 1)
        #expect(ByteFormat.fraction(10, of: 0) == 0)
    }

    @Test func spokenStringHasAUnit() {
        let spoken = ByteFormat.spoken(13_900_000_000)
        #expect(!spoken.isEmpty)
        #expect(spoken.contains("GB"))
    }
}

struct StorageSnapshotTests {
    @Test func derivesUsedAndFractions() {
        let snapshot = StorageSnapshot(
            totalBytes: 128_000_000_000,
            availableBytes: 32_000_000_000,
            capturedAt: .now,
            isAvailable: true
        )

        #expect(snapshot.usedBytes == 96_000_000_000)
        #expect(snapshot.usedFraction == 0.75)
        #expect(snapshot.freeFraction == 0.25)
        #expect(snapshot.freeBytes == 32_000_000_000)
    }

    @Test func neverReportsNegativeUsage() {
        let snapshot = StorageSnapshot(
            totalBytes: 100,
            availableBytes: 200,
            capturedAt: .now,
            isAvailable: true
        )

        #expect(snapshot.usedBytes == 0)
        #expect(snapshot.usedFraction == 0)
    }

    @Test func unavailableHasNoReading() {
        let snapshot = StorageSnapshot.unavailable
        #expect(!snapshot.isAvailable)
        #expect(snapshot.totalBytes == 0)
        #expect(snapshot.usedFraction == 0)
    }
}

struct LibrarySummaryTests {
    @Test func totalsBothMediaTypes() {
        let summary = LibrarySummary(
            photoCount: 300,
            videoCount: 25,
            screenshotCount: 40,
            access: .authorized,
            capturedAt: .now
        )

        #expect(summary.totalAssets == 325)
        #expect(summary.hasContent)
    }

    @Test func emptyLibrary() {
        #expect(!LibrarySummary.empty.hasContent)
        #expect(!LibrarySummary.empty.access.canRead)
    }

    @Test func accessStates() {
        #expect(PhotoAccessState.authorized.canRead)
        #expect(PhotoAccessState.limited.canRead)
        #expect(!PhotoAccessState.denied.canRead)
        #expect(!PhotoAccessState.notDetermined.canRead)
        #expect(PhotoAccessState.limited.isLimited)
    }
}
