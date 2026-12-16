import Foundation

/// Anything that can turn a barcode into a product.
///
/// The app uses `OpenFoodFactsClient`. Tests and previews use a stand-in,
/// and a second source (for example Kroger's product API) can be added
/// later without touching the screens.
protocol FoodLookup {
    /// Looks up a barcode that has already been normalized with `Barcode.normalize`.
    func product(forBarcode barcode: String) async throws(FoodLookupError) -> FoodProduct
}

enum FoodLookupError: Error, Equatable {
    case invalidBarcode
    case notFound
    case offline
    case unavailable

    /// Plain-language message for the scan screen.
    var message: String {
        switch self {
        case .invalidBarcode:
            "That doesn't look like a full barcode. Check the numbers under the bars."
        case .notFound:
            "This one isn't in the food database yet. You can add it from the label."
        case .offline:
            "Couldn't reach the food database. Check your connection and try again."
        case .unavailable:
            "The food database isn't responding right now. Try again in a minute."
        }
    }
}
