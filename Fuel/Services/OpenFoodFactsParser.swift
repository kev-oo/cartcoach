import Foundation

/// Turns an Open Food Facts API response into a `FoodProduct`.
///
/// Kept apart from the network code so it can be tested with saved JSON.
/// The database is crowd-sourced, so the parser expects gaps: numbers that
/// arrive as text, missing per-serving values, and no package size.
enum OpenFoodFactsParser {
    static func product(from data: Data, barcode: String) throws(FoodLookupError) -> FoodProduct {
        let response: Response
        do {
            response = try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw .unavailable
        }
        guard response.status == 1, let product = response.product else {
            throw .notFound
        }

        let nutriments = product.nutriments ?? [:]
        let servingGrams = product.servingQuantity?.value

        let protein = nutriments["proteins_serving"]?.value
            ?? perServing(nutriments["proteins_100g"]?.value, servingGrams: servingGrams)
        let calories = nutriments["energy-kcal_serving"]?.value
            ?? perServing(nutriments["energy-kcal_100g"]?.value, servingGrams: servingGrams)

        return FoodProduct(
            barcode: barcode,
            name: clean(product.productName) ?? "",
            brand: product.brands?.split(separator: ",").first.flatMap { clean(String($0)) },
            imageURL: clean(product.imageFrontSmallURL).flatMap(URL.init(string:)),
            servingSize: clean(product.servingSize),
            proteinPerServing: protein.map { ($0 * 10).rounded() / 10 },
            caloriesPerServing: calories.map { $0.rounded() },
            servingsPerPackage: servings(packageGrams: product.productQuantity?.value, servingGrams: servingGrams)
        )
    }

    /// Converts a per-100 g value to per-serving when the serving weight is known.
    private static func perServing(_ per100g: Double?, servingGrams: Double?) -> Double? {
        guard let per100g, let servingGrams, servingGrams > 0 else { return nil }
        return per100g * servingGrams / 100
    }

    /// Servings per package, rounded to the nearest half, when both weights are known.
    private static func servings(packageGrams: Double?, servingGrams: Double?) -> Double? {
        guard let packageGrams, let servingGrams, servingGrams > 0, packageGrams >= servingGrams else { return nil }
        return (packageGrams / servingGrams * 2).rounded() / 2
    }

    private static func clean(_ text: String?) -> String? {
        let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }
}

// MARK: - API shapes

extension OpenFoodFactsParser {
    struct Response: Decodable {
        var status: Int?
        var product: Product?
    }

    struct Product: Decodable {
        var productName: String?
        var brands: String?
        var imageFrontSmallURL: String?
        var servingSize: String?
        var servingQuantity: LooseNumber?
        var productQuantity: LooseNumber?
        var nutriments: [String: LooseNumber]?

        enum CodingKeys: String, CodingKey {
            case productName = "product_name"
            case brands
            case imageFrontSmallURL = "image_front_small_url"
            case servingSize = "serving_size"
            case servingQuantity = "serving_quantity"
            case productQuantity = "product_quantity"
            case nutriments
        }
    }

    /// A number that may arrive as `12.5`, `"12.5"`, `"12,5"` or something else entirely.
    /// Anything that isn't a number becomes `nil` instead of failing the whole product.
    struct LooseNumber: Decodable {
        var value: Double?

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let number = try? container.decode(Double.self) {
                value = number
            } else if let text = try? container.decode(String.self) {
                value = Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
            } else {
                value = nil
            }
        }
    }
}
