import Foundation

/// What a food database knows about one barcode.
///
/// Every nutrition number is optional because public databases are often
/// incomplete. The product screen asks the user to fill in what's missing
/// from the label on the package.
struct FoodProduct: Identifiable, Equatable, Hashable {
    var id: String { barcode }

    /// Normalized barcode (see `Barcode.normalize`).
    var barcode: String
    var name: String
    var brand: String?
    var imageURL: URL?
    /// The label's serving size, for example "1 container (170 g)".
    var servingSize: String?
    var proteinPerServing: Double?
    var caloriesPerServing: Double?
    var servingsPerPackage: Double?
}
