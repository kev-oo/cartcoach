import Foundation

/// Where an ingredient sits in the store. The shopping list is grouped in this order.
nonisolated enum Aisle: String, CaseIterable, Codable, Sendable {
    case meatAndEggs, dairy, grainsAndBread, produceAndFrozen, pantry

    var title: String {
        switch self {
        case .meatAndEggs: "Meat and eggs"
        case .dairy: "Dairy"
        case .grainsAndBread: "Grains and bread"
        case .produceAndFrozen: "Produce and frozen"
        case .pantry: "Pantry"
        }
    }
}

/// The four meals of a planned day, in order.
nonisolated enum MealSlot: String, CaseIterable, Codable, Sendable {
    case breakfast, lunch, dinner, snack

    var title: String {
        switch self {
        case .breakfast: "Breakfast"
        case .lunch: "Lunch"
        case .dinner: "Dinner"
        case .snack: "Snack"
        }
    }
}

/// A staple the planner can buy, with a typical price and its nutrition per unit.
nonisolated struct Ingredient: Identifiable, Hashable, Sendable {
    /// Stable id, saved on disk with plans and price overrides.
    let id: String
    /// "Eggs", "Chicken thighs".
    let name: String
    /// How a meal names it after the amount: "200 g chicken thighs", "1 cup rice".
    /// Empty when the unit is the food itself: "3 eggs", "1 banana".
    let partName: String
    let aisle: Aisle
    /// Singular: "egg", "g", "cup", "slice", "tbsp", "can".
    let unit: String
    /// What you pick up at the store: "dozen", "3 lb pack".
    let package: String
    let unitsPerPackage: Double
    /// A rough late-2026 New River Valley price for one package.
    let typicalPrice: Double
    let proteinPerUnit: Double
    let caloriesPerUnit: Double
    var carbsPerUnit: Double = 0
    var fatPerUnit: Double = 0

    /// "3 eggs", "2 slices bread", "200 g chicken thighs", "0.5 cup lentils".
    func describe(_ amount: Double) -> String {
        let number = Format.number(amount)
        if unit == "g" { return "\(number) g \(partName)" }
        let unitText = amount > 1 && unit != "tbsp" ? unit + "s" : unit
        return partName.isEmpty ? "\(number) \(unitText)" : "\(number) \(unitText) \(partName)"
    }
}

/// One ingredient in a meal, in the ingredient's unit.
nonisolated struct MealPart: Hashable, Sendable {
    let ingredientID: String
    let amount: Double
}

/// A simple meal with set amounts.
nonisolated struct Meal: Identifiable, Hashable, Sendable {
    /// Stable id, saved on disk with plans.
    let id: String
    let name: String
    let slots: Set<MealSlot>
    let parts: [MealPart]

    var protein: Double { total(\.proteinPerUnit) }
    var calories: Double { total(\.caloriesPerUnit) }
    var carbs: Double { total(\.carbsPerUnit) }
    var fat: Double { total(\.fatPerUnit) }

    /// "3 eggs, 2 slices bread".
    var partsText: String {
        parts.compactMap { part in
            MealCatalog.ingredient(part.ingredientID)?.describe(part.amount)
        }
        .joined(separator: ", ")
    }

    private func total(_ perUnit: KeyPath<Ingredient, Double>) -> Double {
        parts.reduce(0) { sum, part in
            sum + part.amount * (MealCatalog.ingredient(part.ingredientID)?[keyPath: perUnit] ?? 0)
        }
    }
}
