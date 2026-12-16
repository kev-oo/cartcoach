import Foundation

/// Calories and grams of protein, carbs and fat.
nonisolated struct Macros: Equatable, Sendable {
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double

    static let zero = Macros(calories: 0, protein: 0, carbs: 0, fat: 0)

    /// Everything planned for one day of the week. Meals that no longer exist are skipped.
    static func day(_ day: Int, in plan: WeekPlan) -> Macros {
        MealSlot.allCases.compactMap { plan.meal(day: day, slot: $0) }.reduce(.zero) { total, meal in
            Macros(calories: total.calories + meal.calories, protein: total.protein + meal.protein,
                   carbs: total.carbs + meal.carbs, fat: total.fat + meal.fat)
        }
    }
}

/// What a day aims for. Protein and calories come from the goals; fat is 30% of calories
/// and carbs fill the calories that are left.
nonisolated struct MacroAims: Equatable, Sendable {
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double

    static let fatShare = 0.3

    init(goals: PlanGoals) {
        calories = (goals.caloriesLow + goals.caloriesHigh) / 2
        protein = goals.proteinPerDay
        fat = calories * Self.fatShare / 9
        carbs = max(0, (calories - protein * 4 - fat * 9) / 4)
    }

    /// How full a ring is: 0 to 1, full once the aim is reached. No aim gives 0.
    static func progress(_ value: Double, of aim: Double) -> Double {
        guard aim > 0 else { return 0 }
        return min(max(value / aim, 0), 1)
    }
}
