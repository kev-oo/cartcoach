import Foundation
import Testing
@testable import Fuel

struct DayMacrosTests {
    private func sum(_ ids: [String]) -> Macros {
        ids.compactMap(MealCatalog.meal).reduce(.zero) { total, meal in
            Macros(calories: total.calories + meal.calories, protein: total.protein + meal.protein,
                   carbs: total.carbs + meal.carbs, fat: total.fat + meal.fat)
        }
    }

    private func close(_ a: Macros, _ b: Macros, _ tolerance: Double = 0.001) -> Bool {
        abs(a.calories - b.calories) < tolerance && abs(a.protein - b.protein) < tolerance
            && abs(a.carbs - b.carbs) < tolerance && abs(a.fat - b.fat) < tolerance
    }

    @Test func dayTotalsAddTheFourMeals() {
        let expected = sum(["eggs-and-toast", "tuna-pasta", "turkey-chili", "yogurt-banana"])
        #expect(expected.calories > 0)
        #expect(close(Macros.day(0, in: samplePlan()), expected))
    }

    @Test func dayTotalsSkipMissingMeals() {
        let plan = WeekPlan(days: [["eggs-and-toast", "tuna-pasta", "turkey-chili", "gone"]])
        #expect(close(Macros.day(0, in: plan), sum(["eggs-and-toast", "tuna-pasta", "turkey-chili"])))
    }

    @Test func dayOutOfRangeIsZero() {
        #expect(Macros.day(9, in: samplePlan()) == .zero)
    }

    @Test func aimsFromGoals() {
        let aims = MacroAims(goals: PlanGoals(proteinPerDay: 160, caloriesLow: 2600, caloriesHigh: 3000))
        #expect(aims.calories == 2800)
        #expect(aims.protein == 160)
        #expect(abs(aims.fat - 93.333) < 0.01)
        #expect(abs(aims.carbs - 330) < 0.01)
    }

    @Test func carbsAimNeverNegative() {
        let aims = MacroAims(goals: PlanGoals(proteinPerDay: 250, caloriesLow: 1100, caloriesHigh: 1200))
        #expect(aims.carbs == 0)
    }

    @Test func progressCapsAtFull() {
        #expect(MacroAims.progress(200, of: 160) == 1)
        #expect(MacroAims.progress(80, of: 160) == 0.5)
        #expect(MacroAims.progress(5, of: 0) == 0)
    }
}
