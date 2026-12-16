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
}
