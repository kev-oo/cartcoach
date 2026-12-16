import Testing
@testable import Fuel

struct FoodPrefsTests {
    private func prefs(_ choices: [String: FoodChoice]) -> FoodPrefs {
        var prefs = FoodPrefs()
        prefs.choices = choices
        return prefs
    }

    private func meal(_ id: String) throws -> Meal { try #require(MealCatalog.meal(id)) }

    @Test func storedRoundTrips() {
        let original = prefs(["eggs": .dislike, "bananas": .like])
        #expect(FoodPrefs(stored: original.stored) == original)
        #expect(FoodPrefs(stored: "") == FoodPrefs())
        #expect(FoodPrefs(stored: "junk") == FoodPrefs())
        #expect(original.disliked == ["eggs"])
        #expect(original.liked == ["bananas"])
    }

    @Test func allowsAndLikes() throws {
        let foods = prefs(["eggs": .dislike, "bananas": .like])
        #expect(!foods.allows(try meal("eggs-and-toast")))
        #expect(foods.allows(try meal("tuna-pasta")))
        #expect(foods.likes(try meal("yogurt-banana")))
        #expect(!foods.likes(try meal("tuna-pasta")))
        #expect(foods.meals(for: .breakfast).allSatisfy(foods.allows))
    }

    @Test func plansSkipDislikes() {
        let foods = prefs(["eggs": .dislike, "canned-tuna": .dislike])
        for seed in UInt64(1)...5 {
            let result = MealPlanner(tries: 800).make(budget: 75, goals: PlanGoals(), prices: PriceBook(), foods: foods, seed: seed)
            for day in 0..<WeekPlan.dayCount {
                for slot in MealSlot.allCases {
                    let planned = result.plan.meal(day: day, slot: slot)
                    #expect(planned.map(foods.allows) == true, "seed \(seed): \(planned?.id ?? "none")")
                }
            }
        }
    }

    @Test func likesNeverCostProtein() {
        let liked = prefs(["chicken-thighs": .like])
        for seed in UInt64(1)...3 {
            let plain = MealPlanner(tries: 800).make(budget: 60, goals: PlanGoals(), prices: PriceBook(), seed: seed)
            let withLikes = MealPlanner(tries: 800).make(budget: 60, goals: PlanGoals(), prices: PriceBook(), foods: liked, seed: seed)
            #expect(withLikes.totals.proteinPerDay >= plain.totals.proteinPerDay - 1)
            #expect(withLikes.totals.listTotal <= 60.0001)
        }
    }

    @Test func emptySlotFallsBackToAllMeals() {
        let everything = prefs(Dictionary(uniqueKeysWithValues: MealCatalog.ingredients.map { ($0.id, FoodChoice.dislike) }))
        let result = MealPlanner(tries: 300).make(budget: 75, goals: PlanGoals(), prices: PriceBook(), foods: everything, seed: 1)
        #expect(result.plan.isKnown)
        for day in 0..<WeekPlan.dayCount {
            for slot in MealSlot.allCases { #expect(result.plan.meal(day: day, slot: slot) != nil) }
        }
    }

    @Test func alternativesSkipDislikes() {
        let plan = MealPlanner(tries: 800).make(budget: 75, goals: PlanGoals(), prices: PriceBook(), seed: 3).plan
        let foods = prefs(["eggs": .dislike])
        for day in 0..<WeekPlan.dayCount {
            for slot in MealSlot.allCases {
                let options = MealPlanner().alternatives(day: day, slot: slot, in: plan, budget: 200,
                                                         goals: PlanGoals(), prices: PriceBook(), foods: foods)
                #expect(options.allSatisfy(foods.allows))
            }
        }
    }
}
