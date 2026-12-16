import Foundation

/// Package prices for the planner: the user's own where they set one, typical prices otherwise.
nonisolated struct PriceBook: Sendable, Equatable {
    /// Package price by ingredient id.
    var overrides: [String: Double] = [:]

    func packagePrice(_ ingredient: Ingredient) -> Double {
        overrides[ingredient.id] ?? ingredient.typicalPrice
    }

    func unitPrice(_ ingredient: Ingredient) -> Double {
        packagePrice(ingredient) / ingredient.unitsPerPackage
    }

    func isCustom(_ ingredient: Ingredient) -> Bool {
        overrides[ingredient.id] != nil
    }

    /// A price the user can set: more than zero and under $1,000.
    static func isValidOverride(_ price: Double) -> Bool {
        price > 0 && price < 1000
    }
}

extension Meal {
    /// What this meal's amounts cost at unit prices. For comparing meals; the week's real cost is the shopping list.
    nonisolated func cost(with prices: PriceBook) -> Double {
        parts.reduce(0) { sum, part in
            guard let ingredient = MealCatalog.ingredient(part.ingredientID) else { return sum }
            return sum + part.amount * prices.unitPrice(ingredient)
        }
    }
}

/// Daily targets for the planner.
nonisolated struct PlanGoals: Codable, Equatable, Sendable {
    var proteinPerDay: Double = 150
    var caloriesLow: Double = 2400
    var caloriesHigh: Double = 2800

    static let proteinRange: ClosedRange<Double> = 60...250
    static let calorieRange: ClosedRange<Double> = 1400...4000
    /// The calorie range is always at least this wide.
    static let calorieGap: Double = 100

    /// Inside the allowed ranges, with the low calorie target moved down if it isn't 100 below the high one.
    func clamped() -> PlanGoals {
        let protein = min(max(proteinPerDay, Self.proteinRange.lowerBound), Self.proteinRange.upperBound)
        let high = min(max(caloriesHigh, Self.calorieRange.lowerBound + Self.calorieGap), Self.calorieRange.upperBound)
        let low = min(max(caloriesLow, Self.calorieRange.lowerBound), high - Self.calorieGap)
        return PlanGoals(proteinPerDay: protein, caloriesLow: low, caloriesHigh: high)
    }
}
