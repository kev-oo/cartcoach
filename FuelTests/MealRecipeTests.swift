import Testing
import UIKit
@testable import Fuel

struct MealRecipeTests {
    @Test func everyMealHasARecipe() throws {
        for meal in MealCatalog.meals {
            let recipe = try #require(meal.recipe, "\(meal.id) has no recipe")
            #expect((2...6).contains(recipe.steps.count), "\(meal.id) has \(recipe.steps.count) steps")
            #expect(recipe.minutes > 0, "\(meal.id)")
            for step in recipe.steps {
                #expect(!step.text.isEmpty, "\(meal.id)")
                #expect(!step.text.contains("!"), "\(meal.id): \(step.text)")
                if let timer = step.timerMinutes {
                    #expect(timer > 0 && timer <= recipe.minutes, "\(meal.id): timer \(timer)")
                }
            }
        }
    }

    @Test func everyMealHasAPhoto() {
        for meal in MealCatalog.meals {
            #expect(meal.photoName == "meal-\(meal.id)")
            #expect(UIImage(named: meal.photoName) != nil, "\(meal.id) has no photo")
            #expect(meal.recipe?.photoCredit.isEmpty == false, "\(meal.id) has no credit")
        }
    }

    @Test func unknownMealHasNoRecipe() {
        #expect(MealRecipes.recipe(for: "not-a-meal") == nil)
    }
}
