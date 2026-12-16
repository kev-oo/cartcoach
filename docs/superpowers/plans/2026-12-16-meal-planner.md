# Budget Meal Planner Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Drag a weekly budget, tap Make my plan, get 7 days of simple high-protein meals and a shopping list that fits the budget.

**Architecture:** Pure logic (catalog, prices, shopping list, planner) in `Fuel/Features/Planner/Logic/`, no SwiftUI, fully tested. The planner builds thousands of random weeks from a seeded generator and keeps the best score. SwiftData stores the saved plan and price overrides; goals and budget live in `@AppStorage`. Screens in `Fuel/Features/Planner/`.

**Tech Stack:** Swift 6.4 (default MainActor isolation), SwiftUI, SwiftData, Swift Testing, iOS 18.

**Spec:** `docs/superpowers/specs/2026-12-16-meal-planner-design.md`

## Global Constraints

- Offline only. No network, no new dependencies.
- Budget slider $20–$100 in $1 steps, default $40. Protein default 150 g/day (60–250, 5 g steps). Calories default 2,400–2,800/day (1,400–4,000, 100 steps).
- Cost = shopping list total: weekly amount per ingredient rounded up to whole packages × package price.
- A meal appears at most 3 times a week; slots only get meals made for them.
- Priority: budget, then protein (weekly average ≥ goal, every day ≥ 80% of goal), then calories in range, then variety, then lower spend.
- A plan in under 1 second on an iPhone; planning runs off the main thread.
- Copy: short, plain, no exclamation marks. Typical prices are labeled "Typical NRV price"; overrides "Your price".
- Style: system backgrounds, forest accent, `PrimaryButtonStyle` / `QuietButtonStyle`, `entrance` once, `Motion` curves.
- Value types used by the planner are `nonisolated` (or `Sendable` structs) so planning can run in a detached task.
- Build: `xcodebuild -project Fuel.xcodeproj -scheme Fuel -destination 'id=CFEF6D3C-7178-4790-8D0D-26FF7607A702' -derivedDataPath build/dd build`; tests: same with `test` and `-only-testing:FuelTests/<Suite>`.

## Review Focus

1. **Impossible goal** ($20 budget, 250 g protein): a plan still appears, under budget, with `budgetForGoal` > $20; never empty, never a crash. → Task 3 `impossibleGoalStillPlans`.
2. **Odd price overrides** (0, negative, $999): 0 and negatives are rejected; a $999 ingredient simply stops being used. → Task 2 `overrideMustBePositive`, Task 3 `expensiveOverrideIsAvoided`.
3. **Swap with nothing that fits**: alternatives come back empty and the sheet says "No other meals fit this budget". → Task 3 `noAlternativesWhenNothingFits`.
4. **Saved plan from an older catalog** (a meal id that no longer exists): the plan is dropped and setup shows, no crash. → Task 4 `unknownMealDropsPlan`.
5. **Calorie low above high** in the goals sheet: the sheet keeps low ≤ high − 100. → Task 2 `goalsKeepCalorieGap`.

---

### Task 1: Ingredients and meals

**Files:**
- Create: `Fuel/Features/Planner/Logic/Catalog.swift`, `Fuel/Features/Planner/Logic/MealCatalog.swift`
- Test: `FuelTests/MealCatalogTests.swift`

**Interfaces — Produces:**
```swift
nonisolated enum Aisle: String, CaseIterable, Codable, Sendable { case meatAndEggs, dairy, grainsAndBread, produceAndFrozen, pantry
    var title: String }   // "Meat and eggs", "Dairy", "Grains and bread", "Produce and frozen", "Pantry"
nonisolated enum MealSlot: String, CaseIterable, Codable, Sendable { case breakfast, lunch, dinner, snack
    var title: String }
nonisolated struct Ingredient: Identifiable, Hashable, Sendable {
    let id: String; let name: String; let aisle: Aisle
    let unit: String            // singular: "egg", "g", "cup", "slice", "tbsp", "tortilla", "banana"
    let package: String         // "dozen", "3 lb pack", "20 oz loaf"
    let unitsPerPackage: Double; let typicalPrice: Double
    let proteinPerUnit: Double; let caloriesPerUnit: Double }
nonisolated struct MealPart: Hashable, Sendable { let ingredientID: String; let amount: Double }
nonisolated struct Meal: Identifiable, Hashable, Sendable {
    let id: String; let name: String; let slots: Set<MealSlot>; let parts: [MealPart]
    var protein: Double; var calories: Double     // from the catalog
    var partsText: String }                       // "3 eggs, 2 slices bread"
nonisolated enum MealCatalog {
    static let ingredients: [Ingredient]          // the 20 staples in the spec
    static let meals: [Meal]                      // ≥ 20 meals, ≥ 4 per slot
    static func ingredient(_ id: String) -> Ingredient?
    static func meal(_ id: String) -> Meal?
    static func meals(for slot: MealSlot) -> [Meal] }
```
Ids are stable kebab-case strings ("eggs", "chicken-rice-bowl"); they're saved on disk.

- [ ] **Step 1: Write the failing tests** (`@MainActor`-free)
  - `everyPartUsesAKnownIngredient`: every `MealCatalog.meals` part has `MealCatalog.ingredient(id) != nil` and `amount > 0`.
  - `everySlotHasFourMeals`: `MealSlot.allCases.allSatisfy { MealCatalog.meals(for: $0).count >= 4 }` and `meals.count >= 20`.
  - `idsAreUnique`: ingredient ids and meal ids each have no duplicates.
  - `mealNumbersAddUp`: for "eggs-and-toast" (3 eggs, 2 slices bread): `protein == 3 * eggs.proteinPerUnit + 2 * bread.proteinPerUnit`; `partsText == "3 eggs, 2 slices bread"`.
  - `ingredientsAreSane`: every ingredient has `unitsPerPackage > 0`, `typicalPrice > 0`, `proteinPerUnit >= 0`, `caloriesPerUnit > 0`.
- [ ] **Step 2: Run** `-only-testing:FuelTests/MealCatalogTests` → fails to compile (types missing).
- [ ] **Step 3: Implement** the types and the catalog. Prices: rough late-2026 Walmart/Aldi NRV prices. `partsText` pluralizes count units ("3 eggs", "1 cup rice", "200 g chicken thighs"): units "g" and "ml" print as "200 g name"; other units as "amount unit(s) name", except when the unit equals the ingredient ("3 eggs", "2 bananas", "2 tortillas"). Amounts print with `Format.number`.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Add the meal planner's ingredients and meals`.

### Task 2: Prices, goals, plans and the shopping list

**Files:**
- Create: `Fuel/Features/Planner/Logic/PriceBook.swift`, `Fuel/Features/Planner/Logic/WeekPlan.swift`, `Fuel/Features/Planner/Logic/ShoppingList.swift`
- Test: `FuelTests/ShoppingListTests.swift`

**Interfaces — Consumes:** Task 1. **Produces:**
```swift
nonisolated struct PriceBook: Sendable, Equatable {
    var overrides: [String: Double] = [:]
    func packagePrice(_ ingredient: Ingredient) -> Double   // override or typical
    func unitPrice(_ ingredient: Ingredient) -> Double
    func isCustom(_ ingredient: Ingredient) -> Bool
    static func isValidOverride(_ price: Double) -> Bool }  // > 0 and < 1000
extension Meal { func cost(with prices: PriceBook) -> Double }  // per-unit, comparison only
nonisolated struct PlanGoals: Codable, Equatable, Sendable {
    var proteinPerDay: Double = 150; var caloriesLow: Double = 2400; var caloriesHigh: Double = 2800
    func clamped() -> PlanGoals }   // protein 60...250; calories 1400...4000; low ≤ high − 100 (moves low down)
nonisolated struct WeekPlan: Codable, Equatable, Sendable {
    var days: [[String]]            // 7 × 4 meal ids, in MealSlot.allCases order
    func meal(day: Int, slot: MealSlot) -> Meal?
    mutating func set(_ mealID: String, day: Int, slot: MealSlot)
    var mealCounts: [String: Int]
    var isKnown: Bool }             // every id exists in MealCatalog
nonisolated struct ShoppingItem: Identifiable, Equatable, Sendable {
    let ingredient: Ingredient; let amount: Double; let packages: Int; let cost: Double
    var id: String { ingredient.id } }
nonisolated struct PlanTotals: Equatable, Sendable {
    let listTotal: Double; let proteinPerDay: Double; let caloriesPerDay: Double; let lowestDayProtein: Double }
nonisolated enum ShoppingList {
    static func items(for plan: WeekPlan, prices: PriceBook) -> [ShoppingItem]  // sorted by aisle order, then name
    static func totals(for plan: WeekPlan, prices: PriceBook) -> PlanTotals }
```

- [ ] **Step 1: Write the failing tests**
  - `roundsUpToWholePackages`: a plan using "eggs-and-toast" every breakfast (21 eggs) → eggs item `packages == 2` (dozen), `cost == 2 * eggs.typicalPrice`.
  - `totalMatchesItems`: `totals.listTotal == items.map(\.cost).reduce(0, +)` for a mixed plan.
  - `overrideChangesCost`: `PriceBook(overrides: ["eggs": 1.00])` makes the eggs item cost `2.00`; `isCustom(eggs) == true`.
  - `overrideMustBePositive`: `isValidOverride(0) == false`, `(-1) == false`, `(1000) == false`, `(2.5) == true`.
  - `goalsKeepCalorieGap`: `PlanGoals(proteinPerDay: 400, caloriesLow: 3000, caloriesHigh: 2500).clamped()` → protein 250, low 2400, high 2500.
  - `unknownMealIsNotKnown`: a plan containing `"retired-meal"` → `isKnown == false`; `meal(day:slot:)` returns nil for it.
  - `perDayAverages`: totals' `proteinPerDay` equals the week's protein / 7 and `lowestDayProtein` is the minimum day.
- [ ] **Step 2: Run** `-only-testing:FuelTests/ShoppingListTests` → fails to compile.
- [ ] **Step 3: Implement.** Amount per ingredient sums every meal part across all 28 slots; `packages = Int(ceil(amount / unitsPerPackage))`.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `Add prices, goals, week plans and the shopping list`.

### Task 3: The planner

**Files:**
- Create: `Fuel/Features/Planner/Logic/MealPlanner.swift`
- Test: `FuelTests/MealPlannerTests.swift`

**Interfaces — Consumes:** Tasks 1–2. **Produces:**
```swift
nonisolated struct SeededGenerator: RandomNumberGenerator, Sendable { init(seed: UInt64) }  // SplitMix64
nonisolated struct PlanResult: Equatable, Sendable {
    let plan: WeekPlan; let totals: PlanTotals
    let budgetForGoal: Double?   // nil when this plan meets the protein goal; else the lowest whole-dollar budget that does
}
nonisolated struct MealPlanner: Sendable {
    var tries = 3000
    func make(budget: Double, goals: PlanGoals, prices: PriceBook, seed: UInt64) -> PlanResult
    func alternatives(day: Int, slot: MealSlot, in plan: WeekPlan,
                      budget: Double, goals: PlanGoals, prices: PriceBook) -> [Meal]  // ≤ 3, closest cost first
}
```
Scoring (lower is better), the one thing the tests don't pin:
```
over      = max(0, listTotal − budget)
shortfall = max(0, goal − proteinPerDay) + max(0, 0.8·goal − lowestDayProtein)
calsOff   = distance of caloriesPerDay outside [low, high]
repeats   = Σ max(0, count − 1) over meals          (variety; counts > 3 never generated)
score     = 1000·over + 50·shortfall + 0.05·calsOff + 0.5·repeats + 0.1·listTotal
```
Each try fills each slot with a random meal for that slot whose count is still < 3; after the tries, run one improvement pass (for every day and slot, take the best-scoring swap) on the winner. `budgetForGoal`: when `shortfall > 0`, run `make` with budget 10,000 and weights that minimize `listTotal` subject to protein, then `ceil` its total.

- [ ] **Step 1: Write the failing tests** (`tries: 3000`, fixed seeds)
  - `fitsBudgetAndHitsProtein`: budget 60, default goals, seeds 1...5 → `listTotal <= 60`, `proteinPerDay >= 150`, `lowestDayProtein >= 120`, `budgetForGoal == nil`.
  - `respectsRepeatAndSlots`: every `mealCounts` value ≤ 3; every meal at slot `s` has `s` in `slots`.
  - `tightBudgetReportsGoalBudget`: budget 25 → `listTotal <= 25` and `budgetForGoal! > 25`.
  - `impossibleGoalStillPlans`: budget 20, protein 250 → 28 known meals, `listTotal <= 20` if any plan fits (else the cheapest), `budgetForGoal != nil`.
  - `sameSeedSamePlan` / `newSeedNewPlan`: equal for seed 7 twice; differs for seeds 7 and 8.
  - `expensiveOverrideIsAvoided`: `overrides["chicken-thighs"] = 999` → no meal using chicken thighs in the plan.
  - `alternativesFitAndDiffer`: for a budget-60 plan, each alternative ≠ current meal, fits the slot, keeps total ≤ 60 and its count ≤ 3; at most 3.
  - `noAlternativesWhenNothingFits`: budget = the plan's exact `listTotal` with every other meal pricier → `alternatives` is empty (build the situation with overrides making every other meal for that slot cost ≥ $50).
  - `fastEnough`: `make` at budget 40 takes < 1 s (`ContinuousClock`), measured in the test build.
- [ ] **Step 2: Run** `-only-testing:FuelTests/MealPlannerTests` → fails to compile.
- [ ] **Step 3: Implement** with the scoring above. Cache per-meal protein, calories and parts; compute list totals incrementally if `fastEnough` fails.
- [ ] **Step 4: Run** → PASS. If `fitsBudgetAndHitsProtein` fails because $60 truly can't reach 150 g with the catalog's prices, fix the catalog (cheaper protein meals), not the test.
- [ ] **Step 5: Commit** `Add the meal planner`.

### Task 4: Saving plans and prices

**Files:**
- Create: `Fuel/Features/Planner/PlannerStore.swift`
- Modify: `Fuel/App/FuelApp.swift` (`.modelContainer(for: [PantryItem.self, SavedPlan.self, PriceOverride.self])`), `Fuel/Support/PreviewSamples.swift` (same schema)
- Test: `FuelTests/PlannerStoreTests.swift`

**Interfaces — Produces:**
```swift
@Model final class SavedPlan { var planData: Data; var budget: Double; var seed: Int64
    var createdAt: Date; var checked: [String]          // ingredient ids ticked on the list
    init(plan: WeekPlan, budget: Double, seed: UInt64)
    var plan: WeekPlan? }                                // nil if undecodable or !isKnown
@Model final class PriceOverride { @Attribute(.unique) var ingredientID: String; var price: Double }
extension PriceBook { init(_ overrides: [PriceOverride]) }
enum PlannerKeys { static let budget = "planner.budget", protein = "planner.protein",
                   caloriesLow = "planner.caloriesLow", caloriesHigh = "planner.caloriesHigh" }
```
Only one `SavedPlan` is kept: saving a new plan deletes older ones.

- [ ] **Step 1: Write the failing tests** (in-memory container, `@MainActor`)
  - `planRoundTrips`: save a planner result, fetch, `plan == original`.
  - `unknownMealDropsPlan`: `SavedPlan` whose data contains `"retired-meal"` → `plan == nil`.
  - `overridesBuildPriceBook`: two `PriceOverride`s → `PriceBook(overrides).packagePrice` uses them.
- [ ] **Step 2: Run** → fails. **Step 3: Implement.** **Step 4: Run all tests** (the pantry still loads with the bigger schema) → PASS.
- [ ] **Step 5: Commit** `Save meal plans and your own prices`.

### Task 5: Screens

**Files:**
- Create: `Fuel/Features/Planner/PlannerScreen.swift` (setup + plan), `PlanSetupView.swift`, `PlanWeekView.swift`, `SwapSheet.swift`, `GoalsSheet.swift`, `ShoppingListScreen.swift`, `PricesScreen.swift`
- Modify: `Fuel/App/RootView.swift` (new **Plan** tab between Scan and Pantry, `AppTab.plan`, icon `calendar`), `Fuel/Features/Home/HomeScreen.swift` (full-width "Plan my week" tile under the two tiles that switches to the Plan tab), `README.md`

**Interfaces — Consumes:** Tasks 1–4.

Behavior (copy from the spec, quoted strings exact):
- Plan tab (per Kevin, Dec 16: the 2.0 concept makes Plan its own tab): `PlannerScreen` owns its `NavigationStack`. Home tile: with a plan "This week's plan · $38.20 · 152 g a day", without "Pick a budget, get a week of meals". Tap switches to the Plan tab.
- `PlannerScreen` shows setup when there's no saved plan, else the plan. "Make a new plan" returns to setup with the last budget.
- Setup: "Weekly budget" with a `Slider` (20...100, step 1), the amount large with tabular figures; a "Goals" row "150 g protein · 2,400–2,800 cal a day" opening `GoalsSheet`; `PrimaryButtonStyle` "Make my plan". Planning runs in `Task.detached`; the button shows a `ProgressView` meanwhile; seed is random per tap.
- Plan: header "Your week", "$38.20 of $40", "152 g protein a day · 2,610 cal a day". When `budgetForGoal != nil`: "$25 gets you about 110 g a day. $34 reaches 150 g." When prices changed and the total is over: "Over budget by $2.10" plus "Make a new plan". Day chips Mon–Sun, starting on today. Four meal rows: slot title, meal name, `partsText`, "$1.90 · 48 g". Buttons: "Shopping list" (primary), "Make a new plan" (quiet). Toolbar: "Prices".
- `SwapSheet`: up to 3 alternatives, each with name, parts, and the change "+$0.40 · −6 g a day"; empty state "No other meals fit this budget". Choosing saves the plan; checked ids still in the list stay checked.
- `ShoppingListScreen`: header "Shopping list", store line (most picked store via `Stores` over the pantry, omitted if none), sections by `Aisle.title`, rows "2 × dozen eggs" with price, checkbox toggles saved to `SavedPlan.checked`; footer total.
- `PricesScreen`: every ingredient "Eggs, dozen" with price and "Typical NRV price" / "Your price"; tap → alert with a decimal field; invalid values ignored; "Use typical price" removes the override.
- `GoalsSheet`: two steppers (protein; calories low and high), saved with `PlanGoals.clamped()`.

- [ ] **Step 1: Build** → BUILD SUCCEEDED with no new warnings.
- [ ] **Step 2: Run all tests** → TEST SUCCEEDED.
- [ ] **Step 3: Simulator check** (light, dark, large text): Home → Plan my week → $40 → plan shows within 1 s, totals under budget; tap a meal and swap; shopping list totals match the header; set an egg price and see costs change; slide to $20 → goal note shows; relaunch → plan and checkmarks still there.
- [ ] **Step 4: README**: add the planner to "What it does", structure (`Features/Planner/`), test count; Roadmap "Done".
- [ ] **Step 5: Commit** `Add the budget meal planner screens`.
