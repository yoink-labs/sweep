import Foundation
import UIKit

/// The shape of the phone the app is running on, used to build the 3D plate.
///
/// It is resolved from the display, not from a table of hard-coded screen
/// sizes: every iPhone is roughly 2.1–2.2 times taller than it is wide, while
/// an open iPhone Duo is about 1.42. That difference is what changes the model.
/// The cover of the Duo is the same narrow shape, so it is shown closed.
struct DeviceProfile: Equatable, Hashable, Sendable {
    enum Cutout: String, Sendable, Equatable, Hashable {
        case island
        case notch
        /// The cover display's corner camera punch-hole.
        case corner
        case none
    }

    /// A friendly name when the identifier is one we know. Nil is honest: the
    /// UI says "this iPhone" rather than guessing.
    let marketingName: String?
    /// Long side / short side of the display, in points.
    let portraitAspect: CGFloat
    let screenShortSide: CGFloat
    let isFoldable: Bool
    let isOpen: Bool
    /// Whether the active display is wider than it is tall.
    let isLandscape: Bool
    let cutout: Cutout

    static let fallback = DeviceProfile(
        marketingName: nil,
        portraitAspect: 2.17,
        screenShortSide: 402,
        isFoldable: false,
        isOpen: false,
        isLandscape: false,
        cutout: .island
    )

    /// The figure caption under the hero.
    var caption: String {
        if isFoldable {
            return isOpen ? "iPhone Duo, open" : "iPhone Duo, cover"
        }
        return marketingName ?? "this iPhone"
    }

    /// The foldable needs a little more size to read at the same scale as a
    /// tall slab.
    var modelScale: CGFloat {
        isFoldable ? 1.15 : 1
    }

    /// Only an open foldable is drawn in the display's orientation. Slabs and
    /// the closed cover are always portrait, like a phone in the hand.
    var chassisIsLandscape: Bool {
        isFoldable && isOpen && isLandscape
    }

    /// The parts of the profile that change the 3D model. A slab rotating in
    /// the hand keeps the same identity, so the hero is not rebuilt for a
    /// change that does not change its shape.
    var heroIdentity: String {
        [
            String(format: "%.3f", portraitAspect),
            "\(isFoldable)",
            "\(isOpen)",
            "\(chassisIsLandscape)",
            cutout.rawValue,
            marketingName ?? "-",
        ].joined(separator: "|")
    }

    // MARK: Resolution

    static func resolve(screenSize: CGSize, modelIdentifier: String?) -> DeviceProfile {
        let longSide = max(screenSize.width, screenSize.height)
        let shortSide = min(screenSize.width, screenSize.height)

        guard longSide > 0, shortSide > 0 else { return .fallback }

        let aspect = longSide / shortSide
        let isFoldable = aspect < 1.7
        let isOpen = isFoldable && shortSide >= 600

        return DeviceProfile(
            marketingName: marketingName(for: modelIdentifier),
            portraitAspect: min(max(aspect, 1.3), 2.35),
            screenShortSide: shortSide,
            isFoldable: isFoldable,
            isOpen: isOpen,
            isLandscape: screenSize.width > screenSize.height,
            cutout: isFoldable ? (isOpen ? .none : .corner) : cutout(for: modelIdentifier, aspect: aspect)
        )
    }

    /// The active display's shape. `screen` is the scene's screen, never
    /// `UIScreen.main`, so the Duo's two displays are unambiguous.
    @MainActor
    static func current(windowSize: CGSize) -> DeviceProfile {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let screenSize = scene?.screen.bounds.size ?? windowSize
        return resolve(screenSize: screenSize, modelIdentifier: machineIdentifier)
    }

    // MARK: Device identifier

    private static var machineIdentifier: String? {
        if let simulatorIdentifier = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulatorIdentifier
        }

        var systemInfo = utsname()
        guard uname(&systemInfo) == 0 else { return nil }

        return withUnsafeBytes(of: systemInfo.machine) { rawBuffer in
            let bytes = rawBuffer.prefix { $0 != 0 }
            let identifier = String(decoding: bytes, as: UTF8.self)
            return identifier.isEmpty ? nil : identifier
        }
    }

    private static func marketingName(for identifier: String?) -> String? {
        guard let identifier else { return nil }

        let names: [String: String] = [
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            "iPhone18,1": "iPhone 17 Pro",
            "iPhone18,2": "iPhone 17 Pro Max",
            "iPhone18,3": "iPhone 17",
            "iPhone18,4": "iPhone Air",
        ]

        return names[identifier]
    }

    private static func cutout(for identifier: String?, aspect: CGFloat) -> Cutout {
        guard let identifier else {
            return aspect > 1.9 ? .island : .none
        }

        // The SE models are the only recent iPhones without a cutout.
        if identifier == "iPhone12,8" || identifier == "iPhone14,6" {
            return .none
        }

        // iPhone 11 through iPhone 14 (and the 13-series IDs filed under
        // iPhone14,x) have a notch. iPhone 15 and later have the island.
        if identifier.hasPrefix("iPhone11,")
            || identifier.hasPrefix("iPhone12,")
            || identifier.hasPrefix("iPhone13,")
            || identifier.hasPrefix("iPhone14,") {
            return .notch
        }

        return .island
    }
}
