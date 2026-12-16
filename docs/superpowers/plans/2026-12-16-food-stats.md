# Food Stats Look Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show food numbers across CartCoach as icon stat cards, ring cards and photo meal rows, after the form of Kevin's Cal AI screenshots.

**Architecture:** A pure, tested helper computes a day's planned macros and the daily aims. One design-system file holds the shared card views. Each screen swaps its old number layout for those views.

**Tech Stack:** SwiftUI, Swift Testing, Xcode 27.2, iOS 18 target.

**Spec:** docs/superpowers/specs/2026-12-16-food-stats-design.md

## Global Constraints

- Icons: calories `flame.fill`, protein `dumbbell.fill`, carbs `leaf.fill`, fat `drop.fill`, money `dollarsign`.
- Colors: protein `Color.accentColor`, carbs `Brand.gold`, fat muted blue, calories `.primary`; icon circles at ~14% opacity.
- Aims: calories = (low + high) / 2; fat = calories × 0.3 / 9; carbs = max(0, (calories − protein × 4 − fat × 9) / 4).
- Ring fill = planned / aim, clamped to 0...1; aim ≤ 0 gives 0.
- No "left" wording. No exclamation marks. Copy Cal AI's form only.
- Light: white cards, hairline, soft neutral shadow. Dark: secondary system background, no shadow.
- Logic types are `nonisolated`. Build/test: `xcodebuild -project Fuel.xcodeproj -scheme Fuel -destination 'id=CFEF6D3C-7178-4790-8D0D-26FF7607A702' -derivedDataPath build/dd test`.

## Review Focus

- A day with a missing meal (unknown id): totals skip it, no crash. Pinned by `dayTotalsSkipMissingMeals`.
- Planned over the aim: the ring is full, not past full. Pinned by `progressCapsAtFull`.
- Very high protein goal on low calories: carbs aim never negative. Pinned by `carbsAimNeverNegative`.
- Accessibility text sizes: ring row and recipe grid don't truncate numbers (2 columns at AX sizes); checked in the simulator.
- Dark mode: cards visible without the shadow; checked in the simulator.

---

### Task 1: Day macros and aims

**Files:**
- Create: `Fuel/Features/Planner/Logic/DayMacros.swift`
- Test: `FuelTests/DayMacrosTests.swift`

**Interfaces:**
- Produces: `nonisolated struct Macros: Equatable, Sendable { var calories, protein, carbs, fat: Double; static let zero }`, `static func Macros.day(_ day: Int, in plan: WeekPlan) -> Macros`, `nonisolated struct MacroAims: Equatable, Sendable { let calories, protein, carbs, fat: Double; init(goals: PlanGoals) }`, `static func MacroAims.progress(_ value: Double, of aim: Double) -> Double`.

- [ ] **Step 1: Write the failing tests** in `DayMacrosTests`:
  - `dayTotalsAddTheFourMeals`: `Macros.day(0, in: samplePlan())` equals the sum of the four sample meals' calories, protein, carbs, fat (tolerance 0.001).
  - `dayTotalsSkipMissingMeals`: plan with day 0 slot `.snack` set to `"gone"` via `WeekPlan(days:)` gives the sum of the other three.
  - `dayOutOfRangeIsZero`: `Macros.day(9, in: samplePlan()) == .zero`.
  - `aimsFromGoals`: goals protein 160, calories 2600...3000 → calories 2800, protein 160, fat 93.333, carbs 330 (tolerance 0.01).
  - `carbsAimNeverNegative`: protein 250, calories 1400...1500 → carbs 0.
  - `progressCapsAtFull`: `progress(200, of: 160) == 1`, `progress(80, of: 160) == 0.5`, `progress(5, of: 0) == 0`.
- [ ] **Step 2: Run** `... test -only-testing:FuelTests/DayMacrosTests`. Expected: build fails, `Macros` not found.
- [ ] **Step 3: Implement** the types above in `DayMacros.swift`.
- [ ] **Step 4: Run** the same command. Expected: `TEST SUCCEEDED`.
- [ ] **Step 5: Commit** `git commit -m "Add day macros and daily aims"`.

### Task 2: Shared stat views

**Files:**
- Create: `Fuel/DesignSystem/FoodStats.swift`

**Interfaces:**
- Consumes: `Macros`, `MacroAims.progress` from Task 1.
- Produces:
  - `enum Macro: CaseIterable { case calories, protein, carbs, fat }` with `title: String`, `icon: String`, `tint: Color`, `unit: String` ("" for calories, " g" otherwise), `func value(in: Macros) -> Double`, `func value(in: MacroAims) -> Double`.
  - `extension View { func statCard(cornerRadius: CGFloat = 20) -> some View }` — the card surface per Global Constraints (reads `colorScheme`).
  - `struct IconCircle: View { init(icon: String, tint: Color, size: CGFloat = 40) }`.
  - `struct StatCard: View { init(icon: String, tint: Color, label: String, value: String) }` — icon circle, label (footnote, secondary) over value (title3 medium, tabular).
  - `struct RingCard: View { init(macro: Macro, value: Double, aim: Double, wide: Bool) }` — wide: value large left, "Calories planned" and "of N a day", 96 pt ring right; small: value, title, "of N g", 64 pt ring below. Icon centered in the ring. One accessibility element.
  - `struct MacroLine: View { init(meal: Meal) }` — protein, carbs, fat each as small tinted icon + "N g", one line, footnote.

- [ ] **Step 1: Write** the file with `#Preview` blocks for a ring row and a stat grid.
- [ ] **Step 2: Build** `... build`. Expected: `BUILD SUCCEEDED`.
- [ ] **Step 3: Commit** `git commit -m "Add shared food stat cards and rings"`.

### Task 3: Plan tab rings and meal rows

**Files:**
- Modify: `Fuel/Features/Planner/PlanWeekView.swift`, `Fuel/Features/Planner/SwapSheet.swift`

- [ ] **Step 1:** In `PlanWeekView`, add `dayRings` between `dayPicker` and `meals`: one wide calorie `RingCard`, then an `HStack` (a 2-column grid at accessibility sizes) of protein, carbs, fat ring cards, from `Macros.day(day, in: plan)` and `MacroAims(goals: goals)`. Animate ring changes with `Motion.feedback`.
- [ ] **Step 2:** Rewrite `MealRow`: 88 pt rounded photo (`meal.photoName`, `fork.knife` fallback), then slot · price (caption, secondary), name (body medium, 2 lines), flame + calories (subheadline medium), `MacroLine`. Chevron stays. `meals` becomes a `VStack(spacing: 12)` of `.statCard()` rows instead of one gray block with dividers.
- [ ] **Step 3:** In `SwapSheet`, show `MacroLine` and a flame calorie figure on each option.
- [ ] **Step 4: Build and run** in the simulator, Plan tab, light and dark, and one AX text size. Expected: rings change when a day chip is tapped, rows show photos.
- [ ] **Step 5: Commit** `git commit -m "Show day rings and photo meal rows on the plan"`.

### Task 4: Recipe, Home, Product and Pantry

**Files:**
- Modify: `Fuel/Features/Planner/RecipeScreen.swift`, `Fuel/Features/Home/HomeScreen.swift`, `Fuel/Features/Product/ProductScreen.swift`, `Fuel/Features/Pantry/PantryScreen.swift`, `README.md`

- [ ] **Step 1:** Recipe `macros`: 2-column grid of `StatCard`s (calories, protein, carbs, fat) with `.statCard(cornerRadius: 16)`.
- [ ] **Step 2:** Home `WeekCard`: keep its title row; the three numbers become `StatCard`s (Spent `dollarsign` gold, Protein, Per $1 `dumbbell.fill` accent), stacked vertically at AX sizes. The card itself gets `.statCard()`.
- [ ] **Step 3:** Product `ValueSummary`: under the grade line, a row of small `StatCard`s for protein per $1, cost per meal and protein in the container (only those present); drop the joined detail text.
- [ ] **Step 4:** Pantry `PantryRow`: put a small protein icon before the grams per $1 number.
- [ ] **Step 5:** README: one line under features for the stat look.
- [ ] **Step 6: Run the full suite.** Expected: `TEST SUCCEEDED`. Check each screen in the simulator.
- [ ] **Step 7: Commit** `git commit -m "Use stat cards on recipe, home, product and pantry"`.
