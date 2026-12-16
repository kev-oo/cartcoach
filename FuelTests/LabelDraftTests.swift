import Testing
@testable import Fuel

@Suite("Label form")
struct LabelDraftTests {
    @Test("Reads typed numbers", arguments: [
        ("$4.29", 4.29), (" 4.29 ", 4.29), ("4,29", 4.29), ("1,299.50", 1299.5), ("18", 18.0),
    ])
    func readsNumbers(text: String, expected: Double) {
        #expect(LabelDraft.number(text) == expected)
    }

    @Test("Rejects non-numbers", arguments: ["", "abc", "$", "4.2.9"])
    func rejectsNonNumbers(_ text: String) {
        #expect(LabelDraft.number(text) == nil)
    }

    @Test func prefillsFromProductButNotPrice() {
        let draft = LabelDraft(product: PreviewSamples.greekYogurt)
        #expect(draft.name == "Total 0% Milkfat Greek Yogurt")
        #expect(draft.proteinPerServing == "18")
        #expect(draft.servingsPerPackage == "1")
        #expect(draft.caloriesPerServing == "90")
        #expect(draft.price == "")
        #expect(draft.value == nil)
    }

    @Test func valueAppearsOnceRequiredFieldsAreFilled() throws {
        var draft = LabelDraft(product: PreviewSamples.peanutButter)
        draft.price = "$2.97"
        let value = try #require(draft.value)
        #expect(value.totalProtein == 98)
        #expect(draft.canSave)

        draft.servingsPerPackage = ""
        #expect(draft.value == nil)
        #expect(!draft.canSave)
    }

    @Test func handEnteredProductNeedsAName() {
        var draft = LabelDraft(product: FoodProduct(barcode: "0012345678905", name: ""))
        draft.price = "3"
        draft.proteinPerServing = "10"
        draft.servingsPerPackage = "4"
        #expect(draft.value != nil)
        #expect(!draft.canSave)

        draft.name = "  Tofu  "
        #expect(draft.canSave)
        #expect(draft.trimmedName == "Tofu")
    }

    @Test func warnsAboutUnlikelyNumbers() {
        var draft = LabelDraft(product: FoodProduct(barcode: "0012345678905", name: "Shake"))
        draft.proteinPerServing = "30"
        draft.caloriesPerServing = "160"
        #expect(draft.warnings.isEmpty)

        draft.proteinPerServing = "99"
        #expect(draft.warnings.count == 2)  // too much protein, and more protein calories than total
    }
}

@Suite("Filling the label form")
struct LabelDraftFillTests {
    @Test func fillsOnlyWhatTheReadingKnows() {
        var draft = LabelDraft(product: PreviewSamples.greekYogurt)
        let filled = draft.fill(from: LabelReading(price: 1.5, servingsPerPackage: 4))
        #expect(filled == [.price, .servings])
        #expect(draft.price == "1.50")
        #expect(draft.servingsPerPackage == "4")
        #expect(draft.proteinPerServing == "18")  // untouched
        #expect(draft.caloriesPerServing == "90")
    }

    @Test("Writes prices the way a tag shows them", arguments: [(3.24, "3.24"), (3.0, "3"), (2.5, "2.50")])
    func writesPrices(price: Double, expected: String) {
        var draft = LabelDraft(product: PreviewSamples.greekYogurt)
        draft.fill(from: LabelReading(price: price))
        #expect(draft.price == expected)
    }

    @Test func emptyReadingChangesNothing() {
        var draft = LabelDraft(product: PreviewSamples.greekYogurt)
        let before = draft
        #expect(draft.fill(from: LabelReading()).isEmpty)
        #expect(draft == before)
    }
}
