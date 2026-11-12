import CoreGraphics
import Testing
@testable import Sweep

struct DeviceProfileTests {
    @Test func slabWithAKnownIdentifierGetsItsNameAndIsland() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 402, height: 874),
            modelIdentifier: "iPhone18,3"
        )

        #expect(!profile.isFoldable)
        #expect(!profile.isOpen)
        #expect(profile.cutout == .island)
        #expect(profile.caption == "iPhone 17")
        #expect(abs(profile.portraitAspect - 874.0 / 402.0) < 0.001)
    }

    @Test func openDuoIsFoldableAndCaptioned() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 951, height: 669),
            modelIdentifier: nil
        )

        #expect(profile.isFoldable)
        #expect(profile.isOpen)
        #expect(profile.isLandscape)
        #expect(profile.chassisIsLandscape)
        #expect(profile.cutout == .none)
        #expect(profile.caption == "iPhone Duo, open")
        #expect(abs(profile.portraitAspect - 951.0 / 669.0) < 0.001)
    }

    @Test func duoCoverIsClosed() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 466, height: 678),
            modelIdentifier: nil
        )

        #expect(profile.isFoldable)
        #expect(!profile.isOpen)
        #expect(!profile.isLandscape)
        #expect(!profile.chassisIsLandscape)
        #expect(profile.cutout == .corner)
        #expect(profile.caption == "iPhone Duo, cover")
    }

    @Test func unknownIdentifierStaysHonest() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 402, height: 874),
            modelIdentifier: "iPhone99,9"
        )

        #expect(profile.caption == "this iPhone")
        #expect(profile.cutout == .island)
    }

    @Test func notchPhonesGetANotch() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 390, height: 844),
            modelIdentifier: "iPhone14,7"
        )

        #expect(profile.cutout == .notch)
        #expect(profile.caption == "iPhone 14")
    }

    @Test func seHasNoCutout() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 375, height: 667),
            modelIdentifier: "iPhone14,6"
        )

        #expect(profile.cutout == .none)
    }

    @Test func openDuoHeldTallKeepsAPortraitChassis() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 669, height: 951),
            modelIdentifier: nil
        )

        #expect(profile.isOpen)
        #expect(!profile.isLandscape)
        #expect(!profile.chassisIsLandscape)
        #expect(profile.caption == "iPhone Duo, open")
    }

    @Test func slabInLandscapeStaysPortrait() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 874, height: 402),
            modelIdentifier: "iPhone18,3"
        )

        #expect(!profile.isFoldable)
        #expect(profile.isLandscape)
        #expect(!profile.chassisIsLandscape)
    }

    @Test func airIsNamedCorrectly() {
        let profile = DeviceProfile.resolve(
            screenSize: CGSize(width: 420, height: 912),
            modelIdentifier: "iPhone18,4"
        )

        #expect(profile.caption == "iPhone Air")
    }

    @Test func unconfirmedIdentifiersStayHonest() {
        for identifier in ["iPhone17,5", "iPhone18,5", "iPhone19,1"] {
            let profile = DeviceProfile.resolve(
                screenSize: CGSize(width: 402, height: 874),
                modelIdentifier: identifier
            )
            #expect(profile.caption == "this iPhone", "Expected an honest fallback for \(identifier)")
        }
    }

    @Test func slabRotationDoesNotRebuildTheHero() {
        let portrait = DeviceProfile.resolve(
            screenSize: CGSize(width: 402, height: 874),
            modelIdentifier: "iPhone18,3"
        )
        let landscape = DeviceProfile.resolve(
            screenSize: CGSize(width: 874, height: 402),
            modelIdentifier: "iPhone18,3"
        )

        #expect(portrait.heroIdentity == landscape.heroIdentity)
    }

    @Test func openDuoOrientationsHaveDifferentHeroes() {
        let wide = DeviceProfile.resolve(
            screenSize: CGSize(width: 951, height: 669),
            modelIdentifier: nil
        )
        let tall = DeviceProfile.resolve(
            screenSize: CGSize(width: 669, height: 951),
            modelIdentifier: nil
        )

        #expect(wide.heroIdentity != tall.heroIdentity)
    }

    @Test func zeroSizeFallsBack() {
        #expect(DeviceProfile.resolve(screenSize: .zero, modelIdentifier: nil) == .fallback)
    }

    @Test func aspectIsClampedForUnexpectedScreens() {
        let veryTall = DeviceProfile.resolve(
            screenSize: CGSize(width: 200, height: 1000),
            modelIdentifier: nil
        )
        #expect(veryTall.portraitAspect <= 2.35)

        let squareish = DeviceProfile.resolve(
            screenSize: CGSize(width: 600, height: 660),
            modelIdentifier: nil
        )
        #expect(squareish.portraitAspect >= 1.3)
        #expect(squareish.isFoldable)
    }
}
