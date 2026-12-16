import CoreGraphics
import Foundation
import Testing
@testable import Fuel

@Suite("Reading label photos")
struct LabelPhotoModelTests {
    struct FixedReader: TextReader {
        var lines: [TextLine] = []
        /// What each zoomed-in region reads, in `PriceTagParser.retryRegions` order.
        var regions: [[TextLine]] = []
        var fails = false

        func lines(in imageData: Data, region: CGRect?) async throws -> [TextLine] {
            if fails { throw URLError(.cannotDecodeContentData) }
            guard let region, let index = PriceTagParser.retryRegions.firstIndex(of: region) else { return lines }
            return index < regions.count ? regions[index] : []
        }
    }

    @Test func readsANutritionLabel() async {
        let model = LabelPhotoModel(reader: FixedReader(lines: NutritionLabelParserTests.modernLabel))
        let reading = await model.read(Data(), as: .nutritionLabel)
        #expect(reading?.proteinPerServing == 3)
        #expect(reading?.price == nil)
        #expect(model.reading == nil)

        model.didFill([.protein, .servings, .calories])
        #expect(model.note?.text == "Read the protein, servings, and calories from the photo. Check them against the package.")
        #expect(model.note?.isProblem == false)
    }

    @Test func aPriceTagOnlyFillsThePrice() async {
        let model = LabelPhotoModel(reader: FixedReader(lines: [TextLine("$3.24", height: 0.2), TextLine("Protein 30g")]))
        let reading = await model.read(Data(), as: .priceTag)
        #expect(reading == LabelReading(price: 3.24))
    }

    /// What Vision really returned for a tag with a big "$2" and raised "97":
    /// nothing from the whole photo, then different guesses from each zoomed-in part.
    @Test func zoomsInWhenTheWholePhotoShowsNoPrice() async {
        let reader = FixedReader(
            lines: [TextLine("Jif Creamy Peanut Butter 16 oz"), TextLine("Unit price"), TextLine("18.6¢/oz")],
            regions: [
                [TextLine("$29", height: 0.23)],
                [TextLine("$297", height: 0.16)],
                [TextLine("Unit price")],
                [TextLine("$29", height: 0.27)],
                [TextLine("$297", height: 0.27)],
            ]
        )
        let model = LabelPhotoModel(reader: reader)
        #expect(await model.read(Data(), as: .priceTag) == LabelReading(price: 2.97))
    }

    @Test func explainsWhenNothingWasFound() async {
        let model = LabelPhotoModel(reader: FixedReader(lines: [TextLine("FAGE")]))
        #expect(await model.read(Data(), as: .priceTag) == nil)
        #expect(model.note == .init(text: LabelPhotoKind.priceTag.notFoundMessage, isProblem: true))
    }

    @Test func explainsWhenThePhotoCantBeRead() async {
        let model = LabelPhotoModel(reader: FixedReader(fails: true))
        #expect(await model.read(Data(), as: .nutritionLabel) == nil)
        #expect(model.note?.isProblem == true)
    }
}
