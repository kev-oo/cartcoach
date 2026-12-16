import CoreGraphics
import Testing
@testable import Fuel

@Suite("Grouping words into rows")
struct TextLayoutTests {
    private func box(_ text: String, x: Double, y: Double, width: Double = 0.2, height: Double = 0.03) -> TextBox {
        TextBox(text: text, frame: CGRect(x: x, y: y, width: width, height: height))
    }

    @Test func joinsWordsOnTheSameRowLeftToRight() {
        let rows = TextLayout.rows(from: [
            box("230", x: 0.7, y: 0.595, height: 0.06),   // big number, slightly lower
            box("Protein 3g", x: 0.1, y: 0.3),
            box("Calories", x: 0.1, y: 0.6),
            box("Nutrition Facts", x: 0.1, y: 0.9),
        ])
        #expect(rows.map(\.text) == ["Nutrition Facts", "Calories 230", "Protein 3g"])
        #expect(abs(rows[1].height - 0.06) < 0.0001)  // the row keeps its tallest word's height
    }

    /// A big price printed beside two small stacked lines, as on a shelf tag.
    @Test func aTallPriceDoesNotSwallowTheSmallLinesBesideIt() {
        let rows = TextLayout.rows(from: [
            box("$297", x: 0.6, y: 0.30, height: 0.26),
            box("Unit price", x: 0.1, y: 0.44, height: 0.03),
            box("18.6¢/oz", x: 0.1, y: 0.39, height: 0.03),
        ])
        #expect(rows.map(\.text) == ["Unit price", "$297", "18.6¢/oz"])
    }

    @Test func keepsSeparateRowsApart() {
        let rows = TextLayout.rows(from: [
            box("Total Fat 8g", x: 0.1, y: 0.50),
            box("Saturated Fat 1g", x: 0.1, y: 0.46),
        ])
        #expect(rows.count == 2)
    }
}
