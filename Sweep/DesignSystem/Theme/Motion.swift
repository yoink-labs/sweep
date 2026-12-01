import SwiftUI
import UIKit

/// Motion tokens. Every animated view reads these instead of inventing curves,
/// and every token has a Reduce Motion answer.
enum Motion {
    /// Button press.
    static let press = Animation.spring(response: 0.26, dampingFraction: 0.72)
    /// Small state changes.
    static let snap = Animation.spring(response: 0.34, dampingFraction: 0.84)
    /// Layout settling, sheets, big reveals.
    static let settle = Animation.spring(response: 0.62, dampingFraction: 0.86)
    /// Crossfades.
    static let glide = Animation.easeInOut(duration: 0.42)
    /// Slow ambient drift.
    static let drift = Animation.easeInOut(duration: 7).repeatForever(autoreverses: true)
}

extension View {
    /// Applies a token, or nothing when Reduce Motion is on.
    func sweepAnimation<V: Equatable>(_ animation: Animation, value: V, reduceMotion: Bool) -> some View {
        self.animation(reduceMotion ? nil : animation, value: value)
    }
}

/// Haptics, in one place so screens stay declarative.
@MainActor
enum SweepHaptics {
    static func tap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred(intensity: 0.7)
    }

    static func select() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    static func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }
}
