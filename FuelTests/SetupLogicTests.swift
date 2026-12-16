import Testing
import UIKit
@testable import Fuel

struct SetupLogicTests {
    private func expectGoals(_ goals: PlanGoals, _ protein: Double, _ low: Double, _ high: Double, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(goals.proteinPerDay == protein, sourceLocation: sourceLocation)
        #expect(goals.caloriesLow == low, sourceLocation: sourceLocation)
        #expect(goals.caloriesHigh == high, sourceLocation: sourceLocation)
    }

    @Test func goalMath() {
        expectGoals(SetupGoal.buildMuscle.goals(weight: 170), 150, 2500, 2900)
        expectGoals(SetupGoal.loseFat.goals(weight: 170), 170, 1800, 2200)
        expectGoals(SetupGoal.eatForLess.goals(weight: 170), 120, 2200, 2600)
    }

    @Test func extremeWeightsStayInRange() {
        expectGoals(SetupGoal.loseFat.goals(weight: 90), 90, 1400, 1500)
        expectGoals(SetupGoal.buildMuscle.goals(weight: 400), 250, 3900, 4000)
    }

    @Test func aimLine() {
        #expect(SetupText.aim(SetupGoal.buildMuscle.goals(weight: 170)) == "We'll aim for 150 g protein and 2,700 calories a day.")
    }

    @Test func summaryLine() {
        let goals = SetupGoal.buildMuscle.goals(weight: 170)
        #expect(SetupText.summary(goals: goals, budget: 55, store: "Walmart", skipped: 3)
                == "150 g protein · 2,700 cal · $55 a week · Walmart · 3 foods you skip")
        #expect(SetupText.summary(goals: goals, budget: 55, store: nil, skipped: 0) == "150 g protein · 2,700 cal · $55 a week")
        #expect(SetupText.summary(goals: goals, budget: 40, store: nil, skipped: 1) == "150 g protein · 2,700 cal · $40 a week · 1 food you skip")
    }

    @Test func emptySlotNote() throws {
        var foods = FoodPrefs()
        #expect(SetupText.slotNote(.snack, foods: foods) == nil)
        for meal in MealCatalog.meals(for: .snack) {
            for part in meal.parts { foods.choices[part.ingredientID] = .dislike }
        }
        guard case .empty(let text) = try #require(SetupText.slotNote(.snack, foods: foods)) else {
            Issue.record("expected an empty note"); return
        }
        #expect(text.hasPrefix("Every snack has "))
        #expect(text.hasSuffix(". Keep one?"))
        #expect(text.contains(" or "))

        var thin = FoodPrefs()
        let snacks = MealCatalog.meals(for: .snack)
        // Dislike foods until exactly 2 snacks are left.
        for ingredient in MealCatalog.ingredients {
            var trial = thin
            trial.choices[ingredient.id] = .dislike
            if trial.meals(for: .snack).count >= 2 { thin = trial }
            if thin.meals(for: .snack).count == 2 { break }
        }
        #expect(snacks.count > 2)
        #expect(SetupText.slotNote(.snack, foods: thin) == .thin("You'll see the same snack most days."))
    }

    @Test func needsSetup() {
        #expect(SetupText.needsSetup(done: false, hasSavedPlan: false))
        #expect(!SetupText.needsSetup(done: false, hasSavedPlan: true))
        #expect(!SetupText.needsSetup(done: true, hasSavedPlan: false))
    }

    @Test func everyFoodHasAPhoto() {
        for ingredient in MealCatalog.ingredients {
            #expect(FoodPhotos.name(ingredient.id) == "food-\(ingredient.id)")
            #expect(UIImage(named: FoodPhotos.name(ingredient.id)) != nil, "\(ingredient.id) has no photo")
            #expect(FoodPhotos.credit(ingredient.id)?.hasPrefix("Photo: ") == true, "\(ingredient.id) has no credit")
        }
    }
}
