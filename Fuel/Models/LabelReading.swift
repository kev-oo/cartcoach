import Foundation

/// Label numbers that came from somewhere other than the food database:
/// the user's last purchase of the same barcode, or a photo of the package.
///
/// Anything it doesn't know stays `nil`, so filling the form from it never
/// wipes out a number the user already has.
struct LabelReading: Equatable, Sendable {
    var price: Double?
    var proteinPerServing: Double?
    var servingsPerPackage: Double?
    var caloriesPerServing: Double?

    var isEmpty: Bool {
        price == nil && proteinPerServing == nil && servingsPerPackage == nil && caloriesPerServing == nil
    }
}
