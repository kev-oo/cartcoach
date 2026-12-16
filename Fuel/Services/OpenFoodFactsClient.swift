import Foundation

/// Looks up products in Open Food Facts, a free, open food database.
///
/// Data is under the Open Database License, so the app credits
/// Open Food Facts wherever its data is shown.
/// API docs: https://openfoodfacts.github.io/openfoodfacts-server/api/
struct OpenFoodFactsClient: FoodLookup {
    /// Open Food Facts asks every app to identify itself.
    static let userAgent = "CartCoach/0.2 (iOS)"
    static let fields = [
        "product_name", "brands", "image_front_small_url",
        "serving_size", "serving_quantity", "product_quantity", "nutriments",
    ]

    var session: URLSession = .shared

    func product(forBarcode barcode: String) async throws(FoodLookupError) -> FoodProduct {
        var request = URLRequest(url: Self.url(for: barcode))
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw .offline
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 429 || status >= 500 {
            throw .unavailable
        }
        return try OpenFoodFactsParser.product(from: data, barcode: barcode)
    }

    static func url(for barcode: String) -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "world.openfoodfacts.org"
        components.path = "/api/v2/product/\(barcode).json"
        components.queryItems = [URLQueryItem(name: "fields", value: fields.joined(separator: ","))]
        return components.url!
    }
}
