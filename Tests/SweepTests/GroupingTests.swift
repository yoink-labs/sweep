import Foundation
import Testing
import UIKit
@testable import Sweep

/// Grouping and best-pick, measured on generated fixture photographs so the
/// thresholds are tested against real pixels, not hand-picked hashes.
@MainActor
struct GroupingTests {
    private let base = Date(timeIntervalSince1970: 1_700_000_000)

    private func measure(_ kind: SampleArt.Kind) -> ImageFingerprint {
        let image = SampleArt.image(kind, size: CGSize(width: 600, height: 450))
        return ImageFingerprint(image: image.cgImage!)!
    }

    private func asset(_ id: String, at offset: TimeInterval, bytes: Int64? = 1_000, width: Int = 600, favorite: Bool = false) -> LibraryAsset {
        LibraryAsset(id: id, kind: .photo, creationDate: base.addingTimeInterval(offset), pixelWidth: width, pixelHeight: 450, byteSize: bytes, isFavorite: favorite)
    }

    @Test func identicalPixelsHashIdentically() {
        #expect(measure(.scene(seed: 4)) == measure(.scene(seed: 4)))
    }

    @Test func differentScenesAreFarApart() {
        let a = measure(.scene(seed: 1)).hash
        let b = measure(.scene(seed: 2)).hash
        #expect(ImageFingerprint.distance(a, b) > Grouping.Thresholds.standard.similarDistance)
    }

    @Test func nudgedShotsAreCloseButNotCopies() {
        let a = measure(.scene(seed: 9, variant: 0))
        let b = measure(.scene(seed: 9, variant: 1))
        #expect(ImageFingerprint.distance(a.hash, b.hash) <= Grouping.Thresholds.standard.similarDistance)

        let items: [Grouping.Measured] = [
            (asset("a", at: 0, bytes: 1_000), a),
            (asset("b", at: 4, bytes: 1_090), b),
        ]
        #expect(Grouping.duplicates(items).isEmpty, "look-alikes with different files must not be called copies")
        #expect(Grouping.similar(items, excluding: []).count == 1)
    }

    @Test func exactCopiesGroupAndKeepOne() {
        let print = measure(.scene(seed: 3))
        let items: [Grouping.Measured] = [
            (asset("one", at: 0), print),
            (asset("two", at: 0), print),
            (asset("three", at: 0), print),
            (asset("other", at: 0), measure(.scene(seed: 5))),
        ]
        let groups = Grouping.duplicates(items)
        #expect(groups.count == 1)
        #expect(groups[0].assets.count == 3)
        #expect(groups[0].extraBytes == 2_000)
    }

    @Test func similarRespectsTheTimeWindow() {
        let a = measure(.scene(seed: 11, variant: 0))
        let b = measure(.scene(seed: 11, variant: 1))
        let items: [Grouping.Measured] = [
            (asset("early", at: 0, bytes: 1), a),
            (asset("late", at: 3_600, bytes: 2), b),
        ]
        #expect(Grouping.similar(items, excluding: []).isEmpty)
    }

    @Test func screenshotsAndDuplicatesStayOutOfSimilar() {
        let a = measure(.scene(seed: 12, variant: 0))
        let b = measure(.scene(seed: 12, variant: 1))
        var shot = asset("shot", at: 2, bytes: 5)
        shot.isScreenshot = true
        let items: [Grouping.Measured] = [(asset("a", at: 0, bytes: 1), a), (shot, b)]
        #expect(Grouping.similar(items, excluding: []).isEmpty)
        #expect(Grouping.similar([(asset("a", at: 0, bytes: 1), a), (asset("b", at: 1, bytes: 2), b)], excluding: ["a"]).isEmpty)
    }

    @Test func blurIsMeasuredFromPixels() {
        let sharp = measure(.scene(seed: 20))
        let soft = measure(.blurred(seed: 20))
        let threshold = Grouping.Thresholds.standard.blurSharpness
        #expect(sharp.sharpness > threshold)
        #expect(soft.sharpness < threshold)

        let found = Grouping.blurry([(asset("sharp", at: 0), sharp), (asset("soft", at: 1), soft)])
        #expect(found.map(\.id) == ["soft"])
    }

    @Test func flatFramesNeverGroup() {
        let flat = ImageFingerprint(hash: 0, sharpness: 0, meanLuminance: 0, contrast: 0)
        let items: [Grouping.Measured] = [(asset("x", at: 0), flat), (asset("y", at: 0), flat)]
        #expect(Grouping.duplicates(items).isEmpty)
        #expect(Grouping.blurry(items).isEmpty)
    }

    @Test func bestPickPrefersFavouriteThenSharpnessThenResolution() {
        let plain = asset("plain", at: 0, width: 4000)
        let favourite = asset("fav", at: 1, width: 1000, favorite: true)
        #expect(BestPick.keeper(in: [plain, favourite])?.id == "fav")

        let small = asset("small", at: 0, width: 1000)
        let large = asset("large", at: 1, width: 4000)
        #expect(BestPick.keeper(in: [small, large])?.id == "large")
        #expect(BestPick.keeper(in: [small, large], sharpness: ["small": 400, "large": 20])?.id == "small")
    }

    @Test func burstsKeepThePickedFrame() {
        var frames = (0..<4).map { asset("f\($0)", at: Double($0)) }
        for index in frames.indices { frames[index].burstIdentifier = "B" }
        frames[2].isBurstPick = true
        let groups = Grouping.bursts(frames)
        #expect(groups.count == 1)
        #expect(groups[0].suggestedKeeperID == "f2")
    }

    @Test func removingPrunesGroupsAndRepicksKeepers() {
        let group = AssetGroup(id: "g", assets: [asset("a", at: 0), asset("b", at: 1), asset("c", at: 2)], suggestedKeeperID: "a")
        var result = ScanResult(duplicates: [group])
        result = result.removing(["a"])
        #expect(result.duplicates.count == 1)
        #expect(result.duplicates[0].suggestedKeeperID != "a")
        result = result.removing(["b"])
        #expect(result.duplicates.isEmpty, "a group of one is not a group")
    }
}

