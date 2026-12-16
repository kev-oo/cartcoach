import Foundation
import Testing
@testable import Fuel

@Suite("Open Food Facts parsing")
struct OpenFoodFactsParserTests {
    private func parse(_ json: String) throws(FoodLookupError) -> FoodProduct {
        try OpenFoodFactsParser.product(from: Data(json.utf8), barcode: "0689544083016")
    }

    @Test func fullProduct() throws {
        let product = try parse("""
        {
          "status": 1,
          "product": {
            "product_name": " Total 0% Milkfat ",
            "brands": "Fage, Fage USA",
            "image_front_small_url": "https://images.openfoodfacts.org/fage.jpg",
            "serving_size": "1 container (170 g)",
            "serving_quantity": 170,
            "product_quantity": "907",
            "nutriments": {
              "proteins_serving": 18,
              "energy-kcal_serving": 90,
              "energy-kcal_unit": "kcal"
            }
          }
        }
        """)

        #expect(product.barcode == "0689544083016")
        #expect(product.name == "Total 0% Milkfat")
        #expect(product.brand == "Fage")
        #expect(product.imageURL?.absoluteString == "https://images.openfoodfacts.org/fage.jpg")
        #expect(product.servingSize == "1 container (170 g)")
        #expect(product.proteinPerServing == 18)
        #expect(product.caloriesPerServing == 90)
        #expect(product.servingsPerPackage == 5.5)  // 907 / 170 ≈ 5.3, rounded to the nearest half
    }

    @Test func perServingIsWorkedOutFromPer100Grams() throws {
        let product = try parse("""
        {"status": 1, "product": {"product_name": "Peanuts", "serving_quantity": "28",
         "nutriments": {"proteins_100g": "25", "energy-kcal_100g": 571}}}
        """)

        #expect(product.proteinPerServing == 7)
        #expect(product.caloriesPerServing == 160)
        #expect(product.servingsPerPackage == nil)
    }

    @Test func missingDetailsStayEmpty() throws {
        let product = try parse("""
        {"status": 1, "product": {"product_name": "", "nutriments": {}}}
        """)

        #expect(product.name == "")
        #expect(product.brand == nil)
        #expect(product.imageURL == nil)
        #expect(product.proteinPerServing == nil)
    }

    @Test func unknownBarcode() {
        #expect(throws: FoodLookupError.notFound) {
            try parse(#"{"status": 0, "status_verbose": "product not found"}"#)
        }
    }

    @Test func notJSON() {
        #expect(throws: FoodLookupError.unavailable) {
            try parse("<html>Service unavailable</html>")
        }
    }

    @Test func requestURL() {
        let url = OpenFoodFactsClient.url(for: "0689544083016").absoluteString
        #expect(url.hasPrefix("https://world.openfoodfacts.org/api/v2/product/0689544083016.json?fields="))
        #expect(url.contains("nutriments"))
    }
}
