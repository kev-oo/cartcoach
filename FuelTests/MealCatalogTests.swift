import Testing
@testable import Fuel

struct MealCatalogTests {
    @Test func everyPartUsesAKnownIngredient() {
        for meal in MealCatalog.meals {
            for part in meal.parts {
                #expect(MealCatalog.ingredient(part.ingredientID) != nil, "\(meal.id) uses unknown \(part.ingredientID)")
                #expect(part.amount > 0, "\(meal.id) has an empty part")
            }
        }
    }

    @Test func everySlotHasFourMeals() {
        #expect(MealCatalog.meals.count >= 20)
        for slot in MealSlot.allCases {
            #expect(MealCatalog.meals(for: slot).count >= 4, "\(slot) has too few meals")
        }
    }

    @Test func idsAreUnique() {
        let ingredientIDs = MealCatalog.ingredients.map(\.id)
        let mealIDs = MealCatalog.meals.map(\.id)
        #expect(Set(ingredientIDs).count == ingredientIDs.count)
        #expect(Set(mealIDs).count == mealIDs.count)
    }

    @Test func mealNumbersAddUp() throws {
        let meal = try #require(MealCatalog.meal("eggs-and-toast"))
        let eggs = try #require(MealCatalog.ingredient("eggs"))
        let bread = try #require(MealCatalog.ingredient("bread"))
        #expect(meal.protein == 3 * eggs.proteinPerUnit + 2 * bread.proteinPerUnit)
        #expect(meal.calories == 3 * eggs.caloriesPerUnit + 2 * bread.caloriesPerUnit)
        #expect(meal.partsText == "3 eggs, 2 slices bread")
    }

    @Test func ingredientsAreSane() {
        for ingredient in MealCatalog.ingredients {
            #expect(ingredient.unitsPerPackage > 0, "\(ingredient.id)")
            #expect(ingredient.typicalPrice > 0, "\(ingredient.id)")
            #expect(ingredient.proteinPerUnit >= 0, "\(ingredient.id)")
            #expect(ingredient.caloriesPerUnit > 0, "\(ingredient.id)")
        }
    }

    @Test func caloriesMatchMacros() {
        for ingredient in MealCatalog.ingredients {
            let fromMacros = 4 * ingredient.proteinPerUnit + 4 * ingredient.carbsPerUnit + 9 * ingredient.fatPerUnit
            let gap = abs(fromMacros - ingredient.caloriesPerUnit)
            #expect(gap <= 0.2 * ingredient.caloriesPerUnit, "\(ingredient.id): \(fromMacros) vs \(ingredient.caloriesPerUnit)")
            #expect(ingredient.carbsPerUnit >= 0 && ingredient.fatPerUnit >= 0, "\(ingredient.id)")
        }
    }

    @Test func mealMacrosAddUp() throws {
        let meal = try #require(MealCatalog.meal("eggs-and-toast"))
        let eggs = try #require(MealCatalog.ingredient("eggs"))
        let bread = try #require(MealCatalog.ingredient("bread"))
        #expect(meal.carbs == 3 * eggs.carbsPerUnit + 2 * bread.carbsPerUnit)
        #expect(meal.fat == 3 * eggs.fatPerUnit + 2 * bread.fatPerUnit)
    }
}
