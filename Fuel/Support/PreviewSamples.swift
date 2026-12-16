import Foundation
import SwiftData

/// Sample data for SwiftUI previews and tests. Not used by the running app.
enum PreviewSamples {
    static let greekYogurt = FoodProduct(
        barcode: "0689544083016",
        name: "Total 0% Milkfat Greek Yogurt",
        brand: "Fage",
        servingSize: "1 container (170 g)",
        proteinPerServing: 18,
        caloriesPerServing: 90,
        servingsPerPackage: 1
    )

    static let proteinShake = FoodProduct(
        barcode: "0643843714507",
        name: "Vanilla Protein Shake",
        brand: "Premier Protein",
        servingSize: "1 bottle (325 ml)",
        proteinPerServing: 30,
        caloriesPerServing: 160,
        servingsPerPackage: 1
    )

    static let peanutButter = FoodProduct(
        barcode: "0051500255162",
        name: "Creamy Peanut Butter, 16 oz",
        brand: "Jif",
        servingSize: "2 tbsp (32 g)",
        proteinPerServing: 7,
        caloriesPerServing: 190,
        servingsPerPackage: 14
    )

    /// A pantry with a few purchases at realistic prices.
    static let container: ModelContainer = {
        let container = try! ModelContainer(
            for: PantryItem.self, SavedPlan.self, PriceOverride.self, EatenMeal.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let purchases: [(FoodProduct, Double, String)] = [
            (greekYogurt, 1.48, "Walmart"),
            (proteinShake, 3.24, "Aldi"),
            (peanutButter, 2.97, "Kroger"),
        ]
        for (product, price, store) in purchases {
            let value = ProteinValue(
                price: price,
                proteinPerServing: product.proteinPerServing ?? 0,
                servingsPerPackage: product.servingsPerPackage ?? 1,
                caloriesPerServing: product.caloriesPerServing
            )
            container.mainContext.insert(PantryItem(product: product, value: value, store: store))
        }
        return container
    }()

    /// A food lookup that always returns the same answer, after a short pause.
    struct StubLookup: FoodLookup {
        var result: Result<FoodProduct, FoodLookupError>
        var delay: Duration = .milliseconds(400)

        func product(forBarcode barcode: String) async throws(FoodLookupError) -> FoodProduct {
            try? await Task.sleep(for: delay)
            return try result.get()
        }
    }
}
