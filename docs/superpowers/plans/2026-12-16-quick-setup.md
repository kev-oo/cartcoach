# Quick Setup and Food Likes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A first-launch setup (goal and weight, budget, store, swipe deck of foods) that makes the first week, with a planner that never plans disliked foods and leans toward liked ones.

**Architecture:** Pure, tested logic in `Fuel/Features/Setup/Logic/` (food choices, goal math, copy) and a planner change in `MealPlanner`. Screens in `Fuel/Features/Setup/`. Settings live in `@AppStorage` next to the planner's keys. Food photos are already in `Fuel/Assets.xcassets/Foods` as `food-<ingredient id>`.

**Tech Stack:** Swift 6.4 (default MainActor isolation), SwiftUI, SwiftData, Swift Testing, iOS 18.

**Spec:** `docs/superpowers/specs/2026-12-16-quick-setup-design.md`

## Global Constraints

- Offline only, no new dependencies. Weight never leaves the phone.
- CartCoach style: system backgrounds, forest accent, `PrimaryButtonStyle` / `SecondaryButtonStyle` / `QuietButtonStyle`, `Motion` curves. No emoji, no bright colored tiles.
- Copy: short, plain, no exclamation marks. "Not for me" and "Like it", never "Dislike".
- Pure logic types are `nonisolated`.
- Work on a branch `quick-setup`, not main.
- Build: `xcodebuild -project Fuel.xcodeproj -scheme Fuel -destination 'id=CFEF6D3C-7178-4790-8D0D-26FF7607A702' -derivedDataPath build/dd build`; tests: same with `test`, optionally `-only-testing:FuelTests/<Suite>`.

## Review Focus

1. **Every food in a meal time disliked** (say every breakfast): the planner still makes a week, falling back to all meals for that slot, and setup blocks Build my week. → Task 1 `emptySlotFallsBackToAllMeals`, Task 2 `emptySlotNote`.
2. **Existing users** (a saved plan exists): no setup, budget and goals untouched. → Task 2 `needsSetup`.
3. **Weight at the ends** (90 lb losing fat, 400 lb building): goals stay inside the Goals sheet's ranges with at least 100 between the calorie ends. → Task 2 `extremeWeightsStayInRange`.
4. **Foods changed after planning**: the saved week stays, but swaps follow the new choices. → Task 1 `alternativesSkipDislikes`.
5. **Undo on the first card, Skip the rest, very fast swipes**: the deck never shows a card twice or skips one. → Task 3 `FoodDeckState` tests.

---

### Task 1: Food choices in the planner

**Files:** Create `Fuel/Features/Setup/Logic/FoodPrefs.swift`. Modify `Fuel/Features/Planner/Logic/MealPlanner.swift`, `Fuel/Features/Planner/PlannerScreen.swift`, `Fuel/Features/Planner/SwapSheet.swift`. Test: `FuelTests/FoodPrefsTests.swift`.

**Produces:**
```swift
nonisolated enum FoodChoice: String, Codable, Sendable { case like, dislike }
nonisolated struct FoodPrefs: Codable, Equatable, Sendable {
    var choices: [String: FoodChoice] = [:]          // ingredient id → choice; missing = neutral
    var disliked: Set<String>; var liked: Set<String>
    func allows(_ meal: Meal) -> Bool                 // false if any part is disliked
    func likes(_ meal: Meal) -> Bool                  // true if any part is liked
    func meals(for slot: MealSlot) -> [Meal]          // catalog meals for the slot that it allows
    init(stored: String)                              // "" or bad JSON → empty
    var stored: String                                // JSON for @AppStorage
}
enum SetupKeys { static let done = "setup.done", goal = "setup.goal", weight = "setup.weight", store = "setup.store", foods = "setup.foods" }
// MealPlanner
func make(budget: Double, goals: PlanGoals, prices: PriceBook, foods: FoodPrefs = FoodPrefs(), seed: UInt64) -> PlanResult
func alternatives(day: Int, slot: MealSlot, in plan: WeekPlan, budget: Double, goals: PlanGoals, prices: PriceBook, foods: FoodPrefs = FoodPrefs()) -> [Meal]
```

- [ ] Failing tests:
  - `storedRoundTrips`: prefs with eggs disliked and bananas liked → `FoodPrefs(stored: prefs.stored) == prefs`; `FoodPrefs(stored: "")` and `FoodPrefs(stored: "junk")` are empty.
  - `allowsAndLikes`: eggs disliked → `allows(eggs-and-toast) == false`, `allows(tuna-pasta) == true`; bananas liked → `likes(yogurt-banana)`.
  - `plansSkipDislikes`: eggs and canned-tuna disliked, budget 75, default goals, seeds 1...5 → no planned meal contains either.
  - `likesNeverCostProtein`: chicken-thighs liked vs no prefs, same seed and budget 60 → liked plan's protein per day ≥ the other's − 1 and its total ≤ budget.
  - `emptySlotFallsBackToAllMeals`: dislike every ingredient → `make` returns a full week (28 known meals).
  - `alternativesSkipDislikes`: a plan made without prefs, then `alternatives` with eggs disliked never returns a meal with eggs.
- [ ] Implement. `Model` takes `foods`: each slot's meal list keeps only allowed meals, or all meals if none are allowed. `Weights` gains `likes`: planning uses `0.01` per planned meal that `likes`; the score subtracts it. Other weights get `0`.
- [ ] `PlannerScreen` reads `@AppStorage(SetupKeys.foods)` and passes `FoodPrefs(stored:)` to `make`; `SwapSheet` takes `foods: FoodPrefs` and passes it to `alternatives` (`PlanWeekView`/`RecipeScreen` hand it through from `PlannerScreen`).
- [ ] Run all planner suites → PASS. Commit `Skip disliked foods when planning`.

### Task 2: Goal math, setup copy and photos

**Files:** Create `Fuel/Features/Setup/Logic/SetupGoal.swift`, `Fuel/Features/Setup/Logic/SetupText.swift`, `Fuel/Features/Setup/Logic/FoodPhotos.swift`. Test: `FuelTests/SetupLogicTests.swift`.

**Produces:**
```swift
nonisolated enum SetupGoal: String, CaseIterable, Codable, Sendable {
    case buildMuscle, loseFat, eatForLess
    var title: String; var detail: String           // "Build muscle" / "High protein, a little extra food", etc.
    func goals(weight: Double) -> PlanGoals
    static let weightRange: ClosedRange<Double> = 90...400; static let defaultWeight = 170.0
}
nonisolated enum SetupText {
    static func aim(_ goals: PlanGoals) -> String     // "We'll aim for 150 g protein and 2,700 calories a day."
    static func summary(goals: PlanGoals, budget: Double, store: String?, skipped: Int) -> String
        // "150 g protein · 2,700 cal · $55 a week · Walmart · 3 foods you skip"; store and foods parts left out when nil / 0; "1 food you skip"
    static func slotNote(_ slot: MealSlot, foods: FoodPrefs) -> SlotNote?
    static func needsSetup(done: Bool, hasSavedPlan: Bool) -> Bool
}
nonisolated enum SlotNote: Equatable { case empty(String), thin(String) }
nonisolated enum FoodPhotos { static func name(_ id: String) -> String; static func credit(_ id: String) -> String? }  // "food-eggs", "Photo: Jakub Kapusnak, Unsplash"
```

Goal math (per pound; protein rounded to nearest 10, calories to nearest 100, range = aim ± 200, then `clamped()`): buildMuscle 0.9 / 16, loseFat 1.0 / 12, eatForLess 0.7 / 14. `aim` shows the middle of the range.

Slot notes: `.empty` when `foods.meals(for:)` is empty: "Every breakfast has eggs, oats or bread. Keep one?" listing, in catalog order, the lowercased names of the disliked ingredients used by that slot's meals ("a", "a or b", "a, b or c"). `.thin` when 1 or 2 are left: "You'll see the same breakfast most days." Slot names lowercased from `MealSlot.title`.

- [ ] Failing tests:
  - `goalMath`: 170 lb → buildMuscle (150, 2500, 2900), loseFat (170, 1800, 2200), eatForLess (120, 2200, 2600).
  - `extremeWeightsStayInRange`: 90 lb loseFat → (90, 1400, 1500); 400 lb buildMuscle → (250, 3900, 4000).
  - `aimLine`: `aim(buildMuscle at 170)` == "We'll aim for 150 g protein and 2,700 calories a day."
  - `summaryLine`: full and with nil store and 0 skipped ("150 g protein · 2,700 cal · $55 a week"), and "1 food you skip".
  - `emptySlotNote`: dislike every ingredient used by snack meals → `.empty` whose text starts "Every snack has" and ends "Keep one?"; `.thin` for a slot with 2 meals left; nil with no dislikes.
  - `needsSetup`: (false,false) → true; (false,true) → false; (true,false) → false.
  - `everyFoodHasAPhoto`: for each ingredient, `UIImage(named: FoodPhotos.name(id)) != nil` and a non-empty credit.
- [ ] Implement (credits copied from `Design/food-photos.json`). Run → PASS. Commit with the `Foods` asset folder: `Add setup goals, copy and food photos`.

### Task 3: Setup screens and the swipe deck

**Files:** Create `Fuel/Features/Setup/SetupFlow.swift`, `GoalStep.swift`, `StoreStep.swift`, `FoodDeck.swift`, `SetupDoneStep.swift`, `Fuel/Features/Setup/Logic/FoodDeckState.swift`, `Fuel/Features/Planner/PlanMaking.swift`. Modify `Fuel/App/RootView.swift`, `PlannerScreen.swift`. Test: `FuelTests/FoodDeckStateTests.swift`.

**Produces:**
```swift
nonisolated struct FoodDeckState: Equatable, Sendable {
    init(foods: [String], prefs: FoodPrefs = FoodPrefs())
    var current: String?; var position: Int; var count: Int   // "8 of 20" uses position + 1
    mutating func choose(_ choice: FoodChoice?)               // nil = neutral; advances
    mutating func undo()                                      // no-op at the start
    mutating func skipRest()                                  // current becomes nil
    var prefs: FoodPrefs
}
@MainActor enum PlanMaking { static func makeAndSave(budget: Double, goals: PlanGoals, foods: FoodPrefs, overrides: [PriceOverride], in context: ModelContext) async }
struct SetupFlow: View { var onFinish: () -> Void }        // RootView switches to .plan on finish
```

- [ ] Failing `FoodDeckState` tests: `walksTheDeck` (3 foods, like/dislike/neutral → prefs match, current nil), `undoGoesBackOne` (undo after 2 choices removes the second choice and shows that card again), `undoAtStartDoesNothing`, `skipRestKeepsChoices`.
- [ ] Implement `FoodDeckState`, then the screens as the spec describes: progress bar, Back from step 2 on; goal cards plus weight slider (90–400, step 1) with the live `aim` line and "A starting point. Change it any time."; the budget slider as in `PlanSetupView`; store list from `Stores.defaults` plus Skip; the deck (photo card with name and credit, drag past 100 pt or the "Not for me" / "Like it" buttons, Undo, "Skip the rest", "8 of 20"; deck order is `MealCatalog.ingredients`); Done with `summary`, any slot notes (an `.empty` note lists its foods as buttons that set them to neutral, and Build my week is disabled until none are empty).
- [ ] Build my week saves the planner keys, `SetupKeys` (goal, weight, store, foods, done = true), calls `PlanMaking.makeAndSave`, then `onFinish`. `PlannerScreen.makePlan` uses `PlanMaking` too.
- [ ] `RootView` shows `SetupFlow` as a full-screen cover when `SetupText.needsSetup(done:hasSavedPlan:)`.
- [ ] Build, run all tests. Commit `Add the quick setup`.

### Task 4: Settings, usual store, README

**Files:** Create `Fuel/Features/Setup/SettingsScreen.swift`, `FoodListScreen.swift`. Modify `Fuel/Models/Stores.swift`, `Fuel/Features/Home/HomeScreen.swift`, `Fuel/Features/Planner/ShoppingListScreen.swift`, `Fuel/Features/Product/ProductScreen.swift`, `README.md`. Test: `FuelTests/StoreTests.swift`.

**Produces:** `Stores.usual(in items: [PantryItem], fallback: String?) -> String?` (most used, else fallback); `Stores.last(in items: [PantryItem], fallback: String?) -> String?` (last used, else fallback).

- [ ] Failing tests `usualFallsBack` and `lastFallsBack`: empty pantry → fallback; with purchases → the purchase store.
- [ ] Implement; `ShoppingListScreen` uses `usual(…, fallback: setup store)`, `ProductScreen` starts on `last(…, fallback: setup store)`.
- [ ] Settings: a gear button on Home opens `SettingsScreen` with rows Goal and weight, Budget, Store, Foods ("3 you skip, 5 you like"), each opening the same step view; Goal changes rewrite the planner's protein and calorie keys. `FoodListScreen` lists every food with a three-way segmented choice (Like it, Neutral, Not for me), "Swipe again", and, when a saved plan exists, "Your current week stays as it is. Make a new plan to use these." "Run setup again" opens `SetupFlow`.
- [ ] Build, all tests, simulator: fresh install (delete app) → setup end to end; dislike eggs → plan has no eggs; Undo; empty-breakfast block; Settings edits; existing-plan launch skips setup; dark mode and large text.
- [ ] README: setup in "What it does", folder structure, test count, roadmap row, Unsplash credit covers food photos. Commit `Add settings and the usual store`.
