import Foundation
import SwiftData

/// Something the user bought, with the price they paid.
///
/// Stored on the phone with SwiftData. The nutrition numbers are copied in
/// (not looked up again) so the pantry works offline and keeps the user's
/// corrections from the label.
@Model
final class PantryItem {
    var barcode: String
    var name: String
    var brand: String?
    var imageURL: URL?
    var price: Double
    var proteinPerServing: Double
    var servingsPerPackage: Double
    var caloriesPerServing: Double?
    var boughtAt: Date
    /// Where it was bought. `nil` for items saved before stores existed, or when the user skipped it.
    var store: String?

    init(product: FoodProduct, value: ProteinValue, store: String? = nil, boughtAt: Date = .now) {
        barcode = product.barcode
        name = product.name
        brand = product.brand
        imageURL = product.imageURL
        price = value.price
        proteinPerServing = value.proteinPerServing
        servingsPerPackage = value.servingsPerPackage
        caloriesPerServing = value.caloriesPerServing
        self.store = store
        self.boughtAt = boughtAt
    }

    var value: ProteinValue {
        ProteinValue(
            price: price,
            proteinPerServing: proteinPerServing,
            servingsPerPackage: servingsPerPackage,
            caloriesPerServing: caloriesPerServing
        )
    }

    /// What the user entered last time, to pre-fill the form when they scan it again.
    var reading: LabelReading {
        LabelReading(
            price: price,
            proteinPerServing: proteinPerServing,
            servingsPerPackage: servingsPerPackage,
            caloriesPerServing: caloriesPerServing
        )
    }
}
