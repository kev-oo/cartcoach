import Foundation
import Testing
@testable import Fuel

@MainActor
struct StoreTests {
    private let now = Date(timeIntervalSince1970: 1_797_400_000)

    private func item(_ barcode: String, price: Double, store: String?, daysAgo: Int) -> PantryItem {
        PantryItem(
            product: FoodProduct(barcode: barcode, name: "Yogurt"),
            value: ProteinValue(price: price, proteinPerServing: 18, servingsPerPackage: 1, caloriesPerServing: nil),
            store: store,
            boughtAt: now.addingTimeInterval(Double(-daysAgo) * 86_400)
        )
    }

    @Test func normalizedUsesBuiltInSpelling() {
        #expect(Stores.normalized("  walmart ") == "Walmart")
        #expect(Stores.normalized("FOOD LION") == "Food Lion")
        #expect(Stores.normalized(" Hy-Vee  ") == "Hy-Vee")
        #expect(Stores.normalized("   ") == nil)
    }

    @Test func usualFallsBack() {
        #expect(Stores.mostUsed(in: [], fallback: "Aldi") == "Aldi")
        #expect(Stores.mostUsed(in: [item("1", price: 1, store: "Kroger", daysAgo: 0)], fallback: "Aldi") == "Kroger")
    }

    @Test func lastFallsBack() {
        #expect(Stores.lastUsed(in: [item("1", price: 1, store: nil, daysAgo: 0)], fallback: "Lidl") == "Lidl")
        #expect(Stores.lastUsed(in: [item("1", price: 1, store: "Target", daysAgo: 0)], fallback: "Lidl") == "Target")
    }

    @Test func mostUsedCountsPurchases() {
        let items = [item("1", price: 1, store: "Aldi", daysAgo: 0), item("2", price: 1, store: "Walmart", daysAgo: 1),
                     item("3", price: 1, store: "Walmart", daysAgo: 2), item("4", price: 1, store: nil, daysAgo: 3)]
        #expect(Stores.mostUsed(in: items) == "Walmart")
        #expect(Stores.mostUsed(in: [item("1", price: 1, store: nil, daysAgo: 0)]) == nil)
        // A tie goes to the store used most recently.
        #expect(Stores.mostUsed(in: Array(items.prefix(2))) == "Aldi")
    }

    @Test func lastUsedSkipsItemsWithoutAStore() {
        let items = [item("1", price: 1, store: nil, daysAgo: 0), item("1", price: 1, store: "Aldi", daysAgo: 2), item("1", price: 1, store: "Kroger", daysAgo: 5)]
        #expect(Stores.lastUsed(in: items) == "Aldi")
        #expect(Stores.lastUsed(in: []) == nil)
    }

    @Test func choicesAddCustomStoresOnce() {
        let items = [item("1", price: 1, store: "Hy-Vee", daysAgo: 0), item("2", price: 1, store: "Hy-Vee", daysAgo: 1), item("3", price: 1, store: "Walmart", daysAgo: 1), item("4", price: 1, store: "Co-op", daysAgo: 1)]
        #expect(Stores.choices(from: items) == Stores.defaults + ["Co-op", "Hy-Vee"])
    }

    @Test func latestPricePerStoreCheapestFirst() {
        let items = [
            item("0689544083016", price: 1.48, store: "Walmart", daysAgo: 2),
            item("0689544083016", price: 1.60, store: "Walmart", daysAgo: 10),
            item("0689544083016", price: 1.18, store: "Aldi", daysAgo: 4),
            item("0689544083016", price: 0.99, store: nil, daysAgo: 1),
            item("999", price: 0.50, store: "Lidl", daysAgo: 1),
        ]
        let prices = StorePrice.latest(barcode: "0689544083016", in: items)
        #expect(prices.map(\.store) == ["Aldi", "Walmart"])
        #expect(prices.map(\.price) == [1.18, 1.48])
    }

    @Test func noComparisonWithoutABarcode() {
        let items = [item("", price: 1, store: "Aldi", daysAgo: 0), item("", price: 2, store: "Walmart", daysAgo: 0)]
        #expect(StorePrice.latest(barcode: "", in: items).isEmpty)
    }
}
