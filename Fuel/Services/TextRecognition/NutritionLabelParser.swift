import Foundation

/// Finds protein, servings and calories in the text of a US Nutrition Facts panel.
///
/// Photos of labels come back messy: words split across rows, "0" read as "O",
/// and footnotes that also mention calories and protein. Each rule takes the
/// first match from the top, because the real numbers come before the footnotes.
enum NutritionLabelParser {
    static func parse(_ lines: [TextLine]) -> LabelReading {
        let rows = lines.map { normalize($0.text) }
        return LabelReading(
            price: nil,
            proteinPerServing: firstMatch(in: rows, using: protein),
            servingsPerPackage: firstMatch(in: rows, using: servings),
            caloriesPerServing: firstMatch(in: rows, using: calories)
        )
    }

    // MARK: Rules

    /// "Protein 18g", "Protein 18 g", "Protein <1g", "Protein less than 1g", "Protein Og" (zero read as a letter).
    /// Needs the "g" so the footnote "Protein 4 calories per gram" doesn't count.
    private static func protein(_ row: String) -> Double? {
        guard let match = row.firstMatch(of: /\bprotein\s*:?\s*((?:<|less than)\s*)?(\d+(?:\.\d+)?)\s*g\b/) else { return nil }
        if match.output.1 != nil { return 0 }  // "<1g" rounds to nothing
        return Double(match.output.2)
    }

    /// "4 servings per container", "About 14 servings per container",
    /// "Servings per container 4", "Servings Per Container: about 2.5".
    private static func servings(_ row: String) -> Double? {
        if let match = row.firstMatch(of: /(\d+(?:\.\d+)?)\s+servings?\s+per\s+(?:container|package|pack|bag|box|bottle|jar|can)\b/) {
            return Double(match.output.1)
        }
        if let match = row.firstMatch(of: /servings?\s+per\s+(?:container|package|pack|bag|box|bottle|jar|can)\s*:?\s*(?:about\s+)?(\d+(?:\.\d+)?)/) {
            return Double(match.output.1)
        }
        return nil
    }

    /// "Calories 230", "Calories: 230", "Amount per serving Calories 230".
    /// Skips "Calories from Fat 70" and the "2,000 calorie diet" footnote.
    private static func calories(_ row: String) -> Double? {
        guard !row.contains("diet"), !row.contains("per gram") else { return nil }
        // Older labels put "Calories from Fat 70" on the same row as "Calories 230".
        let row = row.replacing(/calories\s+from\s+fat\s*:?\s*\d*/, with: "")
        guard let match = row.firstMatch(of: /\bcalories\s*:?\s*(\d{1,4})\b(?![.,]\d)/) else { return nil }
        return Double(match.output.1)
    }

    // MARK: Helpers

    private static func firstMatch(in rows: [String], using rule: (String) -> Double?) -> Double? {
        rows.lazy.compactMap(rule).first
    }

    /// Lowercases, turns decimal commas into points, and fixes the letter O read
    /// in place of a zero next to a digit or a unit ("1O g", "Og").
    static func normalize(_ text: String) -> String {
        var row = text.lowercased()
        row = row.replacing(/(\d),(\d)/) { "\($0.output.1).\($0.output.2)" }
        row = row.replacing(/(\d)o(?=\d|\s*g\b)/) { "\($0.output.1)0" }
        row = row.replacing(/\bo(\d)/) { "0\($0.output.1)" }
        row = row.replacing(/\bo\s*(?=g\b)/) { _ in "0" }
        return row
    }
}
