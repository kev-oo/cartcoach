import Foundation
import Testing
@testable import Fuel

/// A week with the same four meals every day, except where `change` says otherwise.
func samplePlan(breakfast: String = "eggs-and-toast", lunch: String = "tuna-pasta", dinner: String = "turkey-chili", snack: String = "yogurt-banana",
                change: (day: Int, slot: MealSlot, meal: String)? = nil) -> WeekPlan {
    var plan = WeekPlan(days: Array(repeating: [breakfast, lunch, dinner, snack], count: 7))
    if let change { plan.set(change.meal, day: change.day, slot: change.slot) }
    return plan
}

struct ShoppingListTests {
    private let eggs = MealCatalog.ingredient("eggs")!

    @Test func roundsUpToWholePackages() throws {
        let items = ShoppingList.items(for: samplePlan(), prices: PriceBook())
        let eggItem = try #require(items.first { $0.id == "eggs" })
        #expect(eggItem.amount == 21)
        #expect(eggItem.packages == 2)
        #expect(abs(eggItem.cost - 2 * eggs.typicalPrice) < 0.0001)
    }

    @Test func itemsFollowAisleOrder() {
        let aisles = ShoppingList.items(for: samplePlan(), prices: PriceBook()).map(\.ingredient.aisle)
        let order = aisles.map { Aisle.allCases.firstIndex(of: $0)! }
        #expect(order == order.sorted())
    }

    @Test func totalMatchesItems() {
        let plan = samplePlan(change: (3, .lunch, "chicken-rice-bowl"))
        let items = ShoppingList.items(for: plan, prices: PriceBook())
        let totals = ShoppingList.totals(for: plan, prices: PriceBook())
        #expect(abs(totals.listTotal - items.map(\.cost).reduce(0, +)) < 0.0001)
    }

    @Test func overrideChangesCost() throws {
        let prices = PriceBook(overrides: ["eggs": 1.00])
        let eggItem = try #require(ShoppingList.items(for: samplePlan(), prices: prices).first { $0.id == "eggs" })
        #expect(abs(eggItem.cost - 2.00) < 0.0001)
        #expect(prices.isCustom(eggs))
        #expect(!PriceBook().isCustom(eggs))
        #expect(prices.unitPrice(eggs) == 1.00 / 12)
    }

    @Test func overrideMustBePositive() {
        #expect(!PriceBook.isValidOverride(0))
        #expect(!PriceBook.isValidOverride(-1))
        #expect(!PriceBook.isValidOverride(1000))
        #expect(PriceBook.isValidOverride(2.5))
    }

    @Test func mealCostUsesUnitPrices() throws {
        let meal = try #require(MealCatalog.meal("eggs-and-toast"))
        let bread = try #require(MealCatalog.ingredient("bread"))
        let expected = 3 * eggs.typicalPrice / 12 + 2 * bread.typicalPrice / bread.unitsPerPackage
        #expect(abs(meal.cost(with: PriceBook()) - expected) < 0.0001)
    }

    @Test func goalsKeepCalorieGap() {
        let goals = PlanGoals(proteinPerDay: 400, caloriesLow: 3000, caloriesHigh: 2500).clamped()
        #expect(goals.proteinPerDay == 250)
        #expect(goals.caloriesLow == 2400)
        #expect(goals.caloriesHigh == 2500)
        let low = PlanGoals(proteinPerDay: 10, caloriesLow: 500, caloriesHigh: 9000).clamped()
        #expect(low.proteinPerDay == 60)
        #expect(low.caloriesLow == 1400)
        #expect(low.caloriesHigh == 4000)
    }

    @Test func unknownMealIsNotKnown() {
        let plan = samplePlan(change: (2, .dinner, "retired-meal"))
        #expect(!plan.isKnown)
        #expect(plan.meal(day: 2, slot: .dinner) == nil)
        #expect(samplePlan().isKnown)
        #expect(!WeekPlan(days: [["eggs-and-toast"]]).isKnown)
    }

    @Test func perDayAverages() throws {
        let plan = samplePlan(change: (0, .snack, "peanut-butter-toast"))
        let totals = ShoppingList.totals(for: plan, prices: PriceBook())
        let usual = try ["eggs-and-toast", "tuna-pasta", "turkey-chili", "yogurt-banana"].map { try #require(MealCatalog.meal($0)) }
        let usualDay = usual.map(\.protein).reduce(0, +)
        let firstDay = usualDay - usual[3].protein + MealCatalog.meal("peanut-butter-toast")!.protein
        #expect(abs(totals.proteinPerDay - (usualDay * 6 + firstDay) / 7) < 0.0001)
        #expect(abs(totals.lowestDayProtein - min(usualDay, firstDay)) < 0.0001)
        #expect(plan.mealCounts["peanut-butter-toast"] == 1)
        #expect(plan.mealCounts["yogurt-banana"] == 6)
    }
}
