import Testing
@testable import Fuel

@Suite("Reading a nutrition label")
struct NutritionLabelParserTests {
    /// Lines as Vision returns them from a modern US label photo, after grouping into rows.
    static let modernLabel: [TextLine] = [
        "Nutrition Facts",
        "4 servings per container",
        "Serving size 2/3 cup (55g)",
        "Amount per serving",
        "Calories 230",
        "% Daily Value*",
        "Total Fat 8g 10%",
        "Saturated Fat 1g 5%",
        "Total Carbohydrate 37g 13%",
        "Protein 3g",
        "*The % Daily Value (DV) tells you how much a nutrient in a serving of food",
        "contributes to a daily diet. 2,000 calories a day is used for general nutrition advice.",
    ].map { TextLine($0) }

    @Test func readsAModernLabel() {
        let reading = NutritionLabelParser.parse(Self.modernLabel)
        #expect(reading.proteinPerServing == 3)
        #expect(reading.servingsPerPackage == 4)
        #expect(reading.caloriesPerServing == 230)
        #expect(reading.price == nil)
    }

    @Test func readsAnOlderLabelWithFootnotes() {
        let lines = [
            "Nutrition Facts",
            "Serving Size 1 container (170g)",
            "Servings Per Container 1",
            "Amount Per Serving",
            "Calories 90 Calories from Fat 0",
            "Protein 18g",
            "Calories: 2,000 2,500",
            "Protein 4 Calories per gram",
        ].map { TextLine($0) }
        let reading = NutritionLabelParser.parse(lines)
        #expect(reading.proteinPerServing == 18)
        #expect(reading.servingsPerPackage == 1)
        #expect(reading.caloriesPerServing == 90)
    }

    @Test("Reads servings written different ways", arguments: [
        ("About 14 servings per container", 14.0),
        ("Servings Per Container: about 2.5", 2.5),
        ("servings per container 8", 8.0),
        ("1 serving per container", 1.0),
        ("12 servings per package", 12.0),
        ("About 3,5 servings per container", 3.5),
    ])
    func readsServings(text: String, expected: Double) {
        #expect(NutritionLabelParser.parse([TextLine(text)]).servingsPerPackage == expected)
    }

    @Test("Reads protein despite OCR mistakes", arguments: [
        ("Protein 18g", 18.0),
        ("Protein 18 g", 18.0),
        ("PROTEIN 30g", 30.0),
        ("Protein 1Og", 10.0),     // the zero read as a letter O
        ("Protein Og", 0.0),
        ("Protein <1g", 0.0),
        ("Protein less than 1g", 0.0),
        ("Protein 2.5g", 2.5),
    ])
    func readsProtein(text: String, expected: Double) {
        #expect(NutritionLabelParser.parse([TextLine(text)]).proteinPerServing == expected)
    }

    @Test("Ignores lines that only look like answers", arguments: [
        "Protein 4 Calories per gram",
        "Calories from Fat 70",
        "2,000 calories a day is used for general nutrition advice",
        "Calories: 2,000 2,500",
    ])
    func ignoresDecoys(text: String) {
        #expect(NutritionLabelParser.parse([TextLine(text)]).isEmpty)
    }

    @Test func findsNothingInUnrelatedText() {
        let lines = ["FAGE", "Total 0%", "Greek strained yogurt", "NET WT 5.3 OZ (150g)"].map { TextLine($0) }
        #expect(NutritionLabelParser.parse(lines).isEmpty)
    }
}
