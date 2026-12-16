import Foundation
import Testing
@testable import Fuel

struct MealPlannerTests {
    private let planner = MealPlanner()
    private let goals = PlanGoals()

    @Test(arguments: 1...5 as ClosedRange<UInt64>)
    func fitsBudgetAndHitsProtein(seed: UInt64) {
        let result = planner.make(budget: 60, goals: goals, prices: PriceBook(), seed: seed)
        #expect(result.plan.isKnown)
        #expect(result.totals.listTotal <= 60)
        #expect(result.totals.proteinPerDay >= 150)
        #expect(result.totals.lowestDayProtein >= 120)
        #expect(result.budgetForGoal == nil)
        #expect(result.goalReachable)
    }

    @Test func respectsRepeatAndSlots() {
        let plan = planner.make(budget: 45, goals: goals, prices: PriceBook(), seed: 3).plan
        #expect(plan.mealCounts.values.allSatisfy { $0 <= 3 })
        for day in 0..<7 {
            for slot in MealSlot.allCases {
                #expect(plan.meal(day: day, slot: slot)?.slots.contains(slot) == true)
            }
        }
    }

    @Test func tightBudgetReportsGoalBudget() throws {
        // $55 fits a week but not 180 g a day.
        let result = planner.make(budget: 55, goals: PlanGoals(proteinPerDay: 180), prices: PriceBook(), seed: 1)
        #expect(result.totals.listTotal <= 55)
        let needed = try #require(result.budgetForGoal)
        #expect(needed > 55)
        #expect(needed == needed.rounded(.up))
        #expect(result.goalReachable)
    }

    @Test(arguments: [50.0, 52, 55])
    func neverGoesOverAReachableBudget(budget: Double) {
        let result = planner.make(budget: budget, goals: PlanGoals(proteinPerDay: 180), prices: PriceBook(), seed: 1)
        #expect(result.totals.listTotal <= budget)
    }

    @Test func budgetBelowAnyWeekGivesCheapestWeek() {
        // No week of 28 meals costs $20, so the plan is simply the cheapest one found.
        let result = planner.make(budget: 20, goals: goals, prices: PriceBook(), seed: 1)
        let roomier = planner.make(budget: 100, goals: goals, prices: PriceBook(), seed: 1)
        #expect(result.plan.isKnown)
        #expect(result.totals.listTotal > 20)
        #expect(result.totals.listTotal < roomier.totals.listTotal)
    }

    @Test func impossibleGoalStillPlans() {
        let result = planner.make(budget: 20, goals: PlanGoals(proteinPerDay: 250), prices: PriceBook(), seed: 1)
        #expect(result.plan.isKnown)
        #expect(result.budgetForGoal != nil)
        #expect(!result.goalReachable)
    }

    @Test func sameSeedSamePlan() {
        let first = planner.make(budget: 45, goals: goals, prices: PriceBook(), seed: 7)
        let second = planner.make(budget: 45, goals: goals, prices: PriceBook(), seed: 7)
        #expect(first == second)
    }

    @Test func newSeedNewPlan() {
        let first = planner.make(budget: 45, goals: goals, prices: PriceBook(), seed: 7)
        let second = planner.make(budget: 45, goals: goals, prices: PriceBook(), seed: 8)
        #expect(first.plan != second.plan)
    }

    @Test func expensiveOverrideIsAvoided() {
        let prices = PriceBook(overrides: ["chicken-thighs": 999])
        let plan = planner.make(budget: 60, goals: goals, prices: prices, seed: 2).plan
        let usesThighs = plan.days.joined().contains { id in
            MealCatalog.meal(id)?.parts.contains { $0.ingredientID == "chicken-thighs" } == true
        }
        #expect(!usesThighs)
    }

    @Test func alternativesFitAndDiffer() {
        let result = planner.make(budget: 60, goals: goals, prices: PriceBook(), seed: 4)
        let current = result.plan.meal(day: 2, slot: .dinner)!
        // A little room over the plan's total, so swaps that cost a bit more can fit.
        let options = planner.alternatives(day: 2, slot: .dinner, in: result.plan, budget: 75, goals: goals, prices: PriceBook())
        #expect(!options.isEmpty)
        #expect(options.count <= 3)
        for meal in options {
            #expect(meal.id != current.id)
            #expect(meal.slots.contains(.dinner))
            var swapped = result.plan
            swapped.set(meal.id, day: 2, slot: .dinner)
            #expect(ShoppingList.totals(for: swapped, prices: PriceBook()).listTotal <= 75)
            #expect(swapped.mealCounts[meal.id, default: 0] <= 3)
        }
    }

    @Test func noAlternativesWhenNothingFits() {
        // Every other breakfast needs an ingredient priced out of reach, and the budget is exactly the list.
        let prices = PriceBook(overrides: ["oats": 999, "cheese": 999, "cottage-cheese": 999])
        let plan = samplePlan()
        let budget = ShoppingList.totals(for: plan, prices: prices).listTotal
        let options = planner.alternatives(day: 0, slot: .breakfast, in: plan, budget: budget, goals: goals, prices: prices)
        #expect(options.isEmpty)
    }

    @Test func fastEnough() {
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            _ = planner.make(budget: 40, goals: goals, prices: PriceBook(), seed: 11)
        }
        #expect(elapsed < .seconds(1))
    }
}
