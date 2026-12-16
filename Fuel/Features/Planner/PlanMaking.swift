import SwiftData
import SwiftUI

/// Makes a week off the main thread and saves it. Used by the Plan tab and by setup.
@MainActor
enum PlanMaking {
    static func makeAndSave(budget: Double, goals: PlanGoals, prices: PriceBook, foods: FoodPrefs,
                            in context: ModelContext) async {
        let seed = UInt64.random(in: .min ... .max)
        let result = await Task.detached(priority: .userInitiated) {
            MealPlanner().make(budget: budget, goals: goals, prices: prices, foods: foods, seed: seed)
        }.value
        SavedPlan.save(result, budget: budget, seed: seed, in: context)
    }
}
