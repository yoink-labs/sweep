import Foundation

/// A supporter product the app could offer one day. Sweep has no paywall and
/// gives every feature away; this type exists only so an optional tip jar can
/// be added later without touching the rest of the app.
struct SupporterProduct: Identifiable, Equatable, Sendable {
    let id: String
    let displayName: String
    let displayPrice: String
}

enum PurchaseOutcome: Equatable, Sendable {
    case purchased
    case pending
    case cancelled
    case unavailable
}

/// The single monetization seam. No screen is gated on it, and with no
/// products configured the app behaves exactly as if it did not exist.
@MainActor
protocol PurchasesService: AnyObject {
    var supportsTips: Bool { get }
    func loadSupporterProducts() async -> [SupporterProduct]
    func purchase(productID: String) async -> PurchaseOutcome
}
