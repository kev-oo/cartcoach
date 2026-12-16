import Foundation
import Testing
@testable import Fuel

/// Runs Apple's real text recognition on two test photos, end to end.
///
/// The other photo tests use fixed text. These catch what they can't:
/// Vision reading a split "$2⁹⁷" differently, rows merging, or an iOS update
/// changing what comes back.
@Suite("Reading real photos")
struct LabelPhotoReadingTests {
    private final class BundleToken {}

    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle(for: BundleToken.self).url(forResource: name, withExtension: "png"))
        return try Data(contentsOf: url)
    }

    @Test func readsANutritionFactsPhoto() async throws {
        let model = LabelPhotoModel(reader: VisionTextReader())
        let reading = try #require(await model.read(try fixture("nutrition-label"), as: .nutritionLabel))
        #expect(reading.proteinPerServing == 7)
        #expect(reading.servingsPerPackage == 14)
        #expect(reading.caloriesPerServing == 190)
    }

    /// A shelf tag with a big "$2", raised "97", and a unit price beside it.
    @Test func readsAShelfTagWithRaisedCents() async throws {
        let model = LabelPhotoModel(reader: VisionTextReader())
        let reading = try #require(await model.read(try fixture("price-tag"), as: .priceTag))
        #expect(reading.price == 2.97)
    }
}
