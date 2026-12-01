import Foundation
import StoreKit

/// StoreKit 2 implementation of the tip-jar hook.
///
/// There are no product IDs yet, by design: monetization for Sweep is undecided
/// and nothing is paywalled. When a tip jar is approved, add the product IDs
/// here and the same IDs to `Resources/Sweep.storekit`; the Settings row and
/// the purchase path start working without any other change.
@MainActor
final class StoreKitPurchasesService: PurchasesService {
    private static let supporterProductIDs: Set<String> = []

    var supportsTips: Bool {
        !Self.supporterProductIDs.isEmpty
    }

    func loadSupporterProducts() async -> [SupporterProduct] {
        guard supportsTips else { return [] }
        do {
            let products = try await Product.products(for: Self.supporterProductIDs)
            return products
                .sorted { $0.price < $1.price }
                .map {
                    SupporterProduct(
                        id: $0.id,
                        displayName: $0.displayName,
                        displayPrice: $0.displayPrice
                    )
                }
        } catch {
            return []
        }
    }

    func purchase(productID: String) async -> PurchaseOutcome {
        guard supportsTips else { return .unavailable }
        do {
            guard let product = try await Product.products(for: [productID]).first else {
                return .unavailable
            }
            switch try await product.purchase() {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    return .purchased
                case .unverified:
                    return .unavailable
                }
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .unavailable
            }
        } catch {
            return .unavailable
        }
    }
}
