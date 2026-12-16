import Foundation

/// The built-in staples and meals the planner chooses from.
///
/// Prices are rough Walmart and Aldi prices in the New River Valley, late 2026, and the app labels
/// them as typical. Nutrition is per unit from standard label and USDA values.
nonisolated enum MealCatalog {
    static let ingredients: [Ingredient] = [
        // Meat and eggs
        Ingredient(id: "eggs", name: "Eggs", partName: "", aisle: .meatAndEggs, unit: "egg", package: "dozen", unitsPerPackage: 12, typicalPrice: 3.20, proteinPerUnit: 6.3, caloriesPerUnit: 72, carbsPerUnit: 0.4, fatPerUnit: 4.8),
        Ingredient(id: "chicken-thighs", name: "Chicken thighs", partName: "chicken thighs", aisle: .meatAndEggs, unit: "g", package: "3 lb pack", unitsPerPackage: 1360, typicalPrice: 6.50, proteinPerUnit: 0.19, caloriesPerUnit: 1.2, carbsPerUnit: 0, fatPerUnit: 0.045),
        Ingredient(id: "chicken-breast", name: "Chicken breast", partName: "chicken breast", aisle: .meatAndEggs, unit: "g", package: "3 lb pack", unitsPerPackage: 1360, typicalPrice: 8.97, proteinPerUnit: 0.23, caloriesPerUnit: 1.2, carbsPerUnit: 0, fatPerUnit: 0.026),
        Ingredient(id: "ground-turkey", name: "Ground turkey", partName: "ground turkey", aisle: .meatAndEggs, unit: "g", package: "1 lb pack", unitsPerPackage: 454, typicalPrice: 3.98, proteinPerUnit: 0.19, caloriesPerUnit: 1.5, carbsPerUnit: 0, fatPerUnit: 0.08),
        // Dairy
        Ingredient(id: "greek-yogurt", name: "Greek yogurt, plain", partName: "Greek yogurt", aisle: .dairy, unit: "g", package: "32 oz tub", unitsPerPackage: 907, typicalPrice: 4.48, proteinPerUnit: 0.10, caloriesPerUnit: 0.55, carbsPerUnit: 0.036, fatPerUnit: 0.004),
        Ingredient(id: "milk", name: "Milk, 2%", partName: "milk", aisle: .dairy, unit: "cup", package: "gallon", unitsPerPackage: 16, typicalPrice: 3.18, proteinPerUnit: 8, caloriesPerUnit: 120, carbsPerUnit: 12, fatPerUnit: 5),
        Ingredient(id: "cottage-cheese", name: "Cottage cheese", partName: "cottage cheese", aisle: .dairy, unit: "g", package: "24 oz tub", unitsPerPackage: 680, typicalPrice: 3.48, proteinPerUnit: 0.11, caloriesPerUnit: 0.9, carbsPerUnit: 0.04, fatPerUnit: 0.025),
        Ingredient(id: "cheese", name: "Shredded cheese", partName: "shredded cheese", aisle: .dairy, unit: "g", package: "8 oz bag", unitsPerPackage: 227, typicalPrice: 2.24, proteinPerUnit: 0.25, caloriesPerUnit: 4.0, carbsPerUnit: 0.02, fatPerUnit: 0.33),
        // Grains and bread
        Ingredient(id: "rice", name: "White rice", partName: "rice", aisle: .grainsAndBread, unit: "cup", package: "5 lb bag", unitsPerPackage: 11.3, typicalPrice: 3.68, proteinPerUnit: 13, caloriesPerUnit: 675, carbsPerUnit: 148, fatPerUnit: 1.2),
        Ingredient(id: "oats", name: "Oats", partName: "oats", aisle: .grainsAndBread, unit: "cup", package: "42 oz canister", unitsPerPackage: 15, typicalPrice: 4.28, proteinPerUnit: 10, caloriesPerUnit: 300, carbsPerUnit: 54, fatPerUnit: 5),
        Ingredient(id: "bread", name: "Wheat bread", partName: "bread", aisle: .grainsAndBread, unit: "slice", package: "20 oz loaf", unitsPerPackage: 20, typicalPrice: 1.88, proteinPerUnit: 4, caloriesPerUnit: 80, carbsPerUnit: 14, fatPerUnit: 1),
        Ingredient(id: "pasta", name: "Pasta", partName: "pasta", aisle: .grainsAndBread, unit: "g", package: "1 lb box", unitsPerPackage: 454, typicalPrice: 1.12, proteinPerUnit: 0.13, caloriesPerUnit: 3.6, carbsPerUnit: 0.75, fatPerUnit: 0.015),
        Ingredient(id: "tortillas", name: "Flour tortillas", partName: "", aisle: .grainsAndBread, unit: "tortilla", package: "10 pack", unitsPerPackage: 10, typicalPrice: 2.48, proteinPerUnit: 4, caloriesPerUnit: 140, carbsPerUnit: 24, fatPerUnit: 3.5),
        // Produce and frozen
        Ingredient(id: "frozen-broccoli", name: "Frozen broccoli", partName: "frozen broccoli", aisle: .produceAndFrozen, unit: "cup", package: "12 oz bag", unitsPerPackage: 4, typicalPrice: 1.18, proteinPerUnit: 2.5, caloriesPerUnit: 30, carbsPerUnit: 5, fatPerUnit: 0.3),
        Ingredient(id: "frozen-vegetables", name: "Frozen mixed vegetables", partName: "frozen vegetables", aisle: .produceAndFrozen, unit: "cup", package: "12 oz bag", unitsPerPackage: 3.5, typicalPrice: 1.18, proteinPerUnit: 3, caloriesPerUnit: 60, carbsPerUnit: 12, fatPerUnit: 0.3),
        Ingredient(id: "bananas", name: "Bananas", partName: "", aisle: .produceAndFrozen, unit: "banana", package: "bunch of 6", unitsPerPackage: 6, typicalPrice: 1.50, proteinPerUnit: 1.3, caloriesPerUnit: 105, carbsPerUnit: 27, fatPerUnit: 0.4),
        // Pantry
        Ingredient(id: "canned-tuna", name: "Canned tuna", partName: "tuna", aisle: .pantry, unit: "can", package: "5 oz can", unitsPerPackage: 1, typicalPrice: 1.05, proteinPerUnit: 25, caloriesPerUnit: 120, carbsPerUnit: 0, fatPerUnit: 1.5),
        Ingredient(id: "black-beans", name: "Black beans", partName: "black beans", aisle: .pantry, unit: "can", package: "15 oz can", unitsPerPackage: 1, typicalPrice: 0.89, proteinPerUnit: 21, caloriesPerUnit: 385, carbsPerUnit: 70, fatPerUnit: 1.5),
        Ingredient(id: "lentils", name: "Dry lentils", partName: "lentils", aisle: .pantry, unit: "cup", package: "1 lb bag", unitsPerPackage: 2.3, typicalPrice: 1.48, proteinPerUnit: 46, caloriesPerUnit: 680, carbsPerUnit: 116, fatPerUnit: 2),
        Ingredient(id: "peanut-butter", name: "Peanut butter", partName: "peanut butter", aisle: .pantry, unit: "tbsp", package: "40 oz jar", unitsPerPackage: 70, typicalPrice: 4.98, proteinPerUnit: 3.5, caloriesPerUnit: 95, carbsPerUnit: 3.5, fatPerUnit: 8),
    ]

    static let meals: [Meal] = [
        // Breakfast
        meal("eggs-and-toast", "Eggs and toast", [.breakfast], ("eggs", 3), ("bread", 2)),
        meal("overnight-oats", "Overnight oats with yogurt", [.breakfast], ("oats", 1), ("greek-yogurt", 250), ("milk", 0.5)),
        meal("egg-cheese-burrito", "Egg and cheese burrito", [.breakfast], ("eggs", 4), ("tortillas", 1), ("cheese", 28)),
        meal("peanut-butter-oatmeal", "Peanut butter banana oatmeal", [.breakfast], ("oats", 1), ("milk", 1), ("peanut-butter", 2), ("bananas", 1)),
        meal("cottage-cheese-toast", "Cottage cheese toast", [.breakfast], ("cottage-cheese", 250), ("bread", 2), ("bananas", 1)),
        // Lunch
        meal("chicken-rice-bowl", "Chicken and rice bowl", [.lunch, .dinner], ("chicken-thighs", 250), ("rice", 0.75), ("frozen-broccoli", 1)),
        meal("tuna-pasta", "Tuna pasta", [.lunch], ("canned-tuna", 2), ("pasta", 100), ("frozen-vegetables", 1)),
        meal("bean-cheese-burritos", "Bean and cheese burritos", [.lunch, .dinner], ("black-beans", 1), ("tortillas", 2), ("cheese", 40)),
        meal("turkey-rice-bowl", "Turkey and rice bowl", [.lunch], ("ground-turkey", 227), ("rice", 0.75), ("frozen-vegetables", 1)),
        meal("chicken-wraps", "Chicken wraps", [.lunch], ("chicken-breast", 200), ("tortillas", 2), ("cheese", 28)),
        meal("tuna-toast", "Tuna on toast", [.lunch, .snack], ("canned-tuna", 1), ("bread", 2)),
        // Dinner
        meal("turkey-chili", "Turkey chili", [.dinner], ("ground-turkey", 227), ("black-beans", 0.5), ("rice", 0.5)),
        meal("lentil-curry", "Lentil curry with rice", [.lunch, .dinner], ("lentils", 0.75), ("rice", 0.5), ("frozen-vegetables", 1)),
        meal("chicken-pasta", "Chicken pasta with broccoli", [.dinner], ("chicken-breast", 200), ("pasta", 100), ("frozen-broccoli", 1)),
        meal("egg-fried-rice", "Egg fried rice", [.lunch, .dinner], ("eggs", 4), ("rice", 0.75), ("frozen-vegetables", 1)),
        meal("chicken-burrito-bowl", "Chicken burrito bowl", [.lunch, .dinner], ("chicken-thighs", 200), ("black-beans", 0.5), ("rice", 0.5)),
        // Snack
        meal("yogurt-banana", "Greek yogurt and banana", [.snack], ("greek-yogurt", 300), ("bananas", 1)),
        meal("peanut-butter-toast", "Peanut butter toast with milk", [.snack], ("bread", 2), ("peanut-butter", 2), ("milk", 1)),
        meal("cottage-cheese-banana", "Cottage cheese and banana", [.snack], ("cottage-cheese", 225), ("bananas", 1)),
        meal("boiled-eggs-milk", "Hard-boiled eggs and milk", [.snack], ("eggs", 3), ("milk", 1)),
    ]

    private static let ingredientsByID = Dictionary(uniqueKeysWithValues: ingredients.map { ($0.id, $0) })
    private static let mealsByID = Dictionary(uniqueKeysWithValues: meals.map { ($0.id, $0) })

    static func ingredient(_ id: String) -> Ingredient? { ingredientsByID[id] }
    static func meal(_ id: String) -> Meal? { mealsByID[id] }
    static func meals(for slot: MealSlot) -> [Meal] { meals.filter { $0.slots.contains(slot) } }

    private static func meal(_ id: String, _ name: String, _ slots: Set<MealSlot>, _ parts: (String, Double)...) -> Meal {
        Meal(id: id, name: name, slots: slots, parts: parts.map { MealPart(ingredientID: $0.0, amount: $0.1) })
    }
}
