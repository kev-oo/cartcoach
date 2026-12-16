import Foundation

/// One line on the shopping list: whole packages of one ingredient.
nonisolated struct ShoppingItem: Identifiable, Equatable, Sendable {
    let ingredient: Ingredient
    /// How much the week's meals use, in the ingredient's unit.
    let amount: Double
    let packages: Int
    let cost: Double

    var id: String { ingredient.id }
}

/// The week's numbers. `listTotal` is what the shopping list costs at the register.
nonisolated struct PlanTotals: Equatable, Sendable {
    let listTotal: Double
    let proteinPerDay: Double
    let caloriesPerDay: Double
    let lowestDayProtein: Double
}

nonisolated enum ShoppingList {
    /// Every ingredient the week uses, rounded up to whole packages, in aisle order.
    static func items(for plan: WeekPlan, prices: PriceBook) -> [ShoppingItem] {
        amounts(for: plan)
            .compactMap { id, amount -> ShoppingItem? in
                guard let ingredient = MealCatalog.ingredient(id) else { return nil }
                let packages = Int((amount / ingredient.unitsPerPackage - 1e-9).rounded(.up))
                return ShoppingItem(ingredient: ingredient, amount: amount, packages: packages,
                                    cost: Double(packages) * prices.packagePrice(ingredient))
            }
            .sorted { lhs, rhs in
                let left = Aisle.allCases.firstIndex(of: lhs.ingredient.aisle)!
                let right = Aisle.allCases.firstIndex(of: rhs.ingredient.aisle)!
                return left == right ? lhs.ingredient.name < rhs.ingredient.name : left < right
            }
    }

    static func totals(for plan: WeekPlan, prices: PriceBook) -> PlanTotals {
        let dayMeals = (0..<plan.days.count).map { day in MealSlot.allCases.compactMap { plan.meal(day: day, slot: $0) } }
        let dayProtein = dayMeals.map { $0.map(\.protein).reduce(0, +) }
        let dayCalories = dayMeals.map { $0.map(\.calories).reduce(0, +) }
        let days = Double(max(plan.days.count, 1))
        return PlanTotals(
            listTotal: items(for: plan, prices: prices).map(\.cost).reduce(0, +),
            proteinPerDay: dayProtein.reduce(0, +) / days,
            caloriesPerDay: dayCalories.reduce(0, +) / days,
            lowestDayProtein: dayProtein.min() ?? 0
        )
    }

    /// Total amount of each ingredient across the week, by ingredient id.
    static func amounts(for plan: WeekPlan) -> [String: Double] {
        var amounts: [String: Double] = [:]
        for id in plan.days.joined() {
            for part in MealCatalog.meal(id)?.parts ?? [] {
                amounts[part.ingredientID, default: 0] += part.amount
            }
        }
        return amounts
    }
}
