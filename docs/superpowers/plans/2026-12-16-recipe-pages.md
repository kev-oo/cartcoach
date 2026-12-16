# Recipe Pages Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tap a planned meal to see its photo, time, cost, macros, ingredients and steps, and cook it step by step.

**Architecture:** Nutrition and recipe data are plain values next to the meal catalog in `Fuel/Features/Planner/Logic/`, fully tested. Photos live in the asset catalog. Two screens in `Fuel/Features/Planner/`: `RecipeScreen` and `CookingView`.

**Tech Stack:** Swift 6.4 (default MainActor isolation), SwiftUI, Swift Testing, iOS 18.

**Spec:** `docs/superpowers/specs/2026-12-16-recipe-pages-design.md`

## Global Constraints

- Offline only, no new dependencies.
- CartCoach style: system backgrounds, forest accent, `PrimaryButtonStyle` / `QuietButtonStyle`, `Motion` curves, `entrance` once. No bright macro tiles, no emoji.
- Copy: short, plain, no exclamation marks. Credit line "Photo: <name>, <site>".
- Photos are downloaded only after Kevin approves the list (names, sources, sizes).
- Built on branch `meal-planner` (the planner isn't merged yet).
- Build and tests: same `xcodebuild` commands as the meal planner plan.

## Review Focus

1. **A meal without a photo asset** (a new meal added later): the page shows a quiet placeholder, no crash. → Task 2 `everyMealHasAPhoto` keeps the catalog complete; the screen falls back.
2. **Timer running when you leave the step or close cooking mode**: no crash, no buzz after closing. → Task 3 simulator check.
3. **Free meal cost** (every ingredient set to a tiny price): protein per $1 doesn't divide by zero. → Task 3 `RecipeFacts` test.
4. **Large text**: the facts line and tiles wrap rather than clip. → Task 3 simulator check.
5. **Macro drift**: an ingredient's calories don't match its protein, carbs and fat. → Task 1 `caloriesMatchMacros`.

---

### Task 1: Carbs and fat

**Files:** Modify `Fuel/Features/Planner/Logic/Catalog.swift`, `MealCatalog.swift`. Test: `FuelTests/MealCatalogTests.swift`.

**Produces:** `Ingredient.carbsPerUnit: Double`, `Ingredient.fatPerUnit: Double`; `Meal.carbs`, `Meal.fat`.

- [ ] Failing tests: `caloriesMatchMacros` (for each ingredient, |4p + 4c + 9f − calories| ≤ 20% of calories), `mealMacrosAddUp` (eggs-and-toast carbs and fat equal the sum of their parts).
- [ ] Add the fields with USDA values for each of the 20 ingredients. Run → PASS. Commit `Add carbs and fat to the meal catalog`.

### Task 2: Recipes and photos

**Files:** Create `Fuel/Features/Planner/Logic/MealRecipes.swift`, `Fuel/Assets.xcassets/Meals/meal-<id>.imageset` ×20. Test: `FuelTests/MealRecipeTests.swift`.

**Produces:**
```swift
nonisolated struct RecipeStep: Hashable, Sendable { let text: String; let timerMinutes: Int? }
nonisolated struct Recipe: Hashable, Sendable { let minutes: Int; let steps: [RecipeStep]; let photoCredit: String }
extension Meal { var recipe: Recipe?; var photoName: String }   // "meal-<id>"
enum MealRecipes { static func recipe(for mealID: String) -> Recipe? }
```

- [ ] Failing tests: `everyMealHasARecipe` (2–6 steps, minutes > 0, every timer ≤ minutes, no "!" in any step), `everyMealHasAPhoto` (`UIImage(named: meal.photoName) != nil` and a non-empty credit).
- [ ] Write the 20 recipes with the meals' own amounts.
- [ ] Photos: with Kevin's approval, download the approved stock photos, resize to 1200 px wide JPEG (`sips`), add to the asset catalog, fill in credits. Run → PASS. Commit `Add recipes and photos for the built-in meals`.

### Task 3: Recipe page and cooking mode

**Files:** Create `Fuel/Features/Planner/RecipeScreen.swift`, `CookingView.swift`, `Fuel/Features/Planner/Logic/RecipeFacts.swift`. Modify `PlanWeekView.swift` (tap a row pushes `RecipeScreen`; swap moves to the recipe's Swap button), `README.md`. Test: `FuelTests/RecipeFactsTests.swift`.

**Produces:** `RecipeFacts.line(minutes:cost:customPrices:) -> String` ("15 min · 1 serving · $1.73 at your prices" / "… at typical NRV prices"), `RecipeFacts.proteinPerDollar(protein:cost:) -> String?` (nil when cost < $0.01), `CookingTimer` (pure countdown state: start, remaining(at:), isFinished(at:)).

- [ ] Failing tests for `RecipeFacts` and `CookingTimer`, then implement.
- [ ] Screens as the spec describes. Cooking mode sets `UIApplication.shared.isIdleTimerDisabled` while shown and resets it on close; the timer buzzes with `.sensoryFeedback(.success)` when it ends.
- [ ] Build with no new warnings; run all tests.
- [ ] Simulator: light, dark, large text. Plan → tap a meal → recipe → Steps → Start cooking → step with a timer → start, leave, close → Swap from the recipe.
- [ ] README: recipe pages in "What it does", the roadmap row, test count. Commit `Add recipe pages and cooking mode`.
