import Foundation
import Testing
@testable import Sweep

@MainActor
struct StoreKitPurchasesServiceTests {
    @Test func shipsWithNoProducts() {
        let service = StoreKitPurchasesService()
        #expect(!service.supportsTips)
    }

    @Test func loadingWithoutProductsReturnsEmpty() async {
        let service = StoreKitPurchasesService()
        let products = await service.loadSupporterProducts()
        #expect(products.isEmpty)
    }

    @Test func purchasingWithoutProductsIsUnavailable() async {
        let service = StoreKitPurchasesService()
        let outcome = await service.purchase(productID: "dev.yoinklabs.sweep.tip.placeholder")
        #expect(outcome == .unavailable)
    }
}
