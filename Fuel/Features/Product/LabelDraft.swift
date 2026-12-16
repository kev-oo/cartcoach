import Foundation

/// The editable numbers on the product screen.
///
/// Fields hold text so people can type freely ("$4.29", "4,29", "2.5").
/// `value` turns them into a `ProteinValue` once the required ones are filled in.
struct LabelDraft: Equatable {
    enum Field: Hashable {
        case name, price, protein, servings, calories
    }

    var name: String
    var price = ""
    var proteinPerServing: String
    var servingsPerPackage: String
    var caloriesPerServing: String

    /// Pre-fills everything the food database knew. Price always starts empty.
    init(product: FoodProduct) {
        name = product.name
        proteinPerServing = product.proteinPerServing.map(Self.text) ?? ""
        servingsPerPackage = product.servingsPerPackage.map(Self.text) ?? ""
        caloriesPerServing = product.caloriesPerServing.map(Self.text) ?? ""
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The protein value, once price, protein and servings are valid.
    var value: ProteinValue? {
        guard let price = Self.number(price), price > 0,
              let protein = Self.number(proteinPerServing), protein >= 0,
              let servings = Self.number(servingsPerPackage), servings > 0
        else { return nil }

        return ProteinValue(
            price: price,
            proteinPerServing: protein,
            servingsPerPackage: servings,
            caloriesPerServing: Self.number(caloriesPerServing)
        )
    }

    var canSave: Bool {
        value != nil && !trimmedName.isEmpty
    }

    /// Gentle checks for numbers that are probably typos or bad database data.
    var warnings: [String] {
        var warnings: [String] = []
        let protein = Self.number(proteinPerServing)
        if let protein, protein > 75 {
            warnings.append("That's a lot of protein for one serving. Double-check the label.")
        }
        if let protein, let calories = Self.number(caloriesPerServing), calories > 0, protein * 4 > calories * 1.1 {
            warnings.append("The protein has more calories than the whole serving, so one of these numbers is off.")
        }
        return warnings
    }

    /// Reads a typed number. Accepts "$4.29", " 4.29 ", "4,29" and "1,299.50".
    static func number(_ text: String) -> Double? {
        var cleaned = text
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "$", with: "")
        let commas = cleaned.filter { $0 == "," }.count
        if commas == 1, !cleaned.contains(".") {
            cleaned = cleaned.replacingOccurrences(of: ",", with: ".")  // "4,29" as a decimal comma
        } else {
            cleaned = cleaned.replacingOccurrences(of: ",", with: "")  // "1,299.50" thousands
        }
        guard let value = Double(cleaned), value.isFinite else { return nil }
        return value
    }

    /// Writes a number back into a field: "18", "2.5".
    static func text(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).grouping(.never))
    }
}
