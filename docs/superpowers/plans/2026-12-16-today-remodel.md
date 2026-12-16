# Today Remodel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remodel CartCoach after Kevin's Cal AI screenshots: a Today tab with eaten-vs-aim rings, a floating + action grid, a full-screen scanner with tips, and one clean look across the app.

**Architecture:** A SwiftData `EatenMeal` record plus pure, tested helpers (`DayLog`, `WeekStrip`) feed a new `TodayScreen`. Shared look pieces (ink buttons, background wash, week strip) live in the design system. Root tabs become Today, Plan, Pantry plus a separate + slot.

**Tech Stack:** SwiftUI, SwiftData, Swift Testing, Xcode 27.2, iOS 18 target (iOS 27 simulator).

**Spec:** docs/superpowers/specs/2026-12-16-today-remodel-design.md

## Global Constraints

- Copy Cal AI's form only: no name, apple logo, decorations, streaks, people photos, "AI" claims. No exclamation marks.
- System default font design app-wide; primary buttons are near-black 56 pt capsules.
- Chrome is black/white/gray. Macro colors: protein accent (forest), carbs `Brand.gold`, fat `Brand.fatBlue`, calories primary.
- Eaten records snapshot calories, protein, carbs, fat and cost; one per (day, slot); only today or earlier can be ticked.
- Left = max(aim − eaten, 0); past the aim show "over" with eaten − aim.
- No widget, no Apple Health, no food search.
- Build/test: `xcodebuild -project Fuel.xcodeproj -scheme Fuel -destination 'id=CFEF6D3C-7178-4790-8D0D-26FF7607A702' -derivedDataPath build/dd test`.

## Review Focus

- Ticking a meal twice on the same day and slot: one record, then none. Pinned by `toggleAddsThenRemoves`.
- Swapping a meal after eating it: the eaten numbers don't change. Pinned by `eatenKeepsItsNumbers`.
- A future day: can't be ticked. Pinned by `futureDaysCantBeTicked`.
- Over the aim: "over" amount, never negative "left". Pinned by `leftNeverNegative` and `overAmount`.
- Week strip across a month boundary and on Sunday (plan weeks start Monday). Pinned by `weekStartsMonday` and `sundayBelongsToItsWeek`.

---

### Task 1: Eaten meals and day logic

**Files:**
- Create: `Fuel/Features/Today/Logic/DayLog.swift`, `Fuel/Features/Today/EatenMeal.swift`
- Modify: `Fuel/App/FuelApp.swift` (add `EatenMeal.self` to the container), `Fuel/Support/PreviewSamples.swift` (same)
- Test: `FuelTests/DayLogTests.swift`

**Interfaces:**
- Produces:
  - `@Model final class EatenMeal { var day: Date; var slot: String; var mealID: String; var eatenAt: Date; var calories, protein, carbs, fat, cost: Double; init(meal: Meal, slot: MealSlot, cost: Double, day: Date, at: Date) }` with `var macros: Macros`.
  - `@MainActor enum EatenLog { static func toggle(_ meal: Meal, slot: MealSlot, cost: Double, on day: Date, now: Date, in context: ModelContext) -> Bool }` — returns false and does nothing for a future day; matches by start of day + slot; removes if present, else inserts.
  - `nonisolated enum DayLog { static func eaten(_ records: [Macros]) -> Macros; static func left(aim: Double, eaten: Double) -> Double; static func over(aim: Double, eaten: Double) -> Double }`.
  - `nonisolated enum WeekStrip { static func days(containing date: Date, calendar: Calendar = .current) -> [Date] }` — seven start-of-day dates, Monday first (matches `PlanText.dayIndex`).
- Consumes: `Macros`, `MacroAims` from the food stats work.

- [ ] **Step 1: Write failing tests** in `DayLogTests` (in-memory `ModelContainer` like `PlannerStoreTests`):
  - `toggleAddsThenRemoves`: toggle eggs-and-toast breakfast today → 1 record; again → 0.
  - `eatenKeepsItsNumbers`: record stores the meal's calories/protein/carbs/fat and the given cost; later toggling a different meal in another slot leaves it unchanged.
  - `futureDaysCantBeTicked`: toggle with `day` = tomorrow → returns false, 0 records.
  - `leftNeverNegative`: `left(aim: 100, eaten: 130) == 0`, `left(aim: 100, eaten: 40) == 60`.
  - `overAmount`: `over(aim: 100, eaten: 130) == 30`, `over(aim: 100, eaten: 40) == 0`.
  - `eatenSums`: `eaten([a, b])` adds each field.
  - `weekStartsMonday`: for Wed Dec 16 2026 → first is Mon Dec 14, last Sun Dec 20, count 7.
  - `sundayBelongsToItsWeek`: Sun Jan 3 2027 → first is Mon Dec 28 2026.
- [ ] **Step 2: Run** `... test -only-testing:FuelTests/DayLogTests`. Expected: build fails, `EatenMeal` not found.
- [ ] **Step 3: Implement** the interfaces above; register the model in the app and preview containers.
- [ ] **Step 4: Run** the same. Expected: `TEST SUCCEEDED`.
- [ ] **Step 5: Commit** `git commit -m "Track eaten meals for the day"`.

### Task 2: The look

**Files:**
- Create: `Fuel/DesignSystem/Look.swift` (move `InkButtonStyle`, `OutlineButtonStyle` here from `SetupChrome.swift`)
- Modify: `Fuel/DesignSystem/Brand.swift`, `Fuel/App/RootView.swift`, `Fuel/Features/Setup/SetupChrome.swift`

**Interfaces:**
- Produces: `PrimaryButtonStyle` restyled to the ink capsule (56 pt, `Color.primary` fill, `Color(.systemBackground)` text); `SecondaryButtonStyle` → white capsule with hairline; `extension View { func pageWash() -> some View }` (top gradient, cool gray-white to system background, ~320 pt, ignores safe area; dark mode: system background); `struct RoundIconButton: View { init(_ systemImage: String, label: String, action: () -> Void) }` (44 pt white circle, `statCard` surface).
- [ ] **Step 1:** Implement; set `.fontDesign(.default)` on the tabs in `RootView`.
- [ ] **Step 2: Build.** Expected: `BUILD SUCCEEDED`; full suite still passes.
- [ ] **Step 3: Commit** `git commit -m "Move the app to the ink look"`.

### Task 3: Today screen

**Files:**
- Create: `Fuel/Features/Today/TodayScreen.swift`, `Fuel/Features/Today/WeekStripView.swift`, `Fuel/Features/Today/TodayStats.swift`, `Fuel/Features/Today/TodayMealRow.swift`
- Delete: `Fuel/Features/Home/HomeScreen.swift` contents except `AppTab`, `WeekSummary` users (move `AppTab` to `RootView.swift`)

**Interfaces:**
- Consumes: Task 1 (`EatenMeal`, `EatenLog`, `DayLog`, `WeekStrip`), Task 2 look, `RingCard`, `StatCard`, `MealThumbnail`, `CalorieLabel`, `MacroLine`, `WeekSummary.lastSevenDays`.
- Produces: `struct TodayScreen: View { @Binding var selection: AppTab }`; `struct WeekStripView: View { init(days: [Date], selected: Binding<Date>, progress: (Date) -> Double?, today: Date) }` (reused by Plan); `RingCard` gains a `caption: String` parameter so it can say "Calories left"/"Calories over"/"Calories planned".
- [ ] **Step 1:** Header (brand + title, spend pill → Pantry, gear → Settings sheet), week strip, stats pager (`TabView` `.page` with custom dots; page 1 rings left/over; page 2 spend, per $1, meals eaten, weekly budget bar), Today's meals with Ate it buttons (`EatenLog.toggle`, light haptic), future days show "planned" and hide Ate it, no-plan empty card.
- [ ] **Step 2: Build and run** in the simulator: tick a meal → rings drop, strip ring fills; untick → back; pick tomorrow → planned, no buttons.
- [ ] **Step 3: Commit** `git commit -m "Add the Today screen"`.

### Task 4: Tabs, + grid and scanner

**Files:**
- Create: `Fuel/Features/Today/ActionGrid.swift`, `Fuel/Features/Scan/ScanSheet.swift`, `Fuel/Features/Scan/ScanTips.swift`
- Modify: `Fuel/App/RootView.swift`, `Fuel/Features/Scan/ScanScreen.swift` (fold into the sheet), `Fuel/Features/Scan/Viewfinder.swift`

- [ ] **Step 1:** Tabs Today / Plan / Pantry plus an `.add` tab with `role: .search` and a `plus` image; selecting it restores the previous tab and shows `ActionGrid` (dim + blur, 2×2 white tiles: Scan barcode, Read a label, Plan my week, Shopping list; + becomes ×). Fallback per spec if the slot can't stay unselected.
- [ ] **Step 2:** `ScanSheet` full-screen: camera or no-camera fallback (typed barcode, debug samples), close and ? buttons, white brackets, Barcode / Food label mode buttons, shutter + photo library in label mode reusing `CameraPicker`/`LabelPhotoModel`, product opens in the sheet's navigation stack.
- [ ] **Step 3:** `ScanTips` pages (copy from the spec), shown first time (`@AppStorage("scan.tipsSeen")`) and from ?, photos from `Fuel/Assets.xcassets/Meals` with credits.
- [ ] **Step 4: Build and run:** + opens the grid, each tile goes where the spec says, scanner sample lookup opens a product, tips show once.
- [ ] **Step 5: Commit** `git commit -m "Add the + actions and the scanner sheet"`.

### Task 5: Plan, Pantry and finish

**Files:**
- Modify: `Fuel/Features/Planner/PlanWeekView.swift`, `Fuel/Features/Pantry/PantryScreen.swift`, `README.md`

- [ ] **Step 1:** Plan: wash background, bold title, `WeekStripView` in place of the day chips (no eaten rings).
- [ ] **Step 2:** Pantry: wash, bold title, white rounded rows (name; protein icon + "18 g per $1 · $5.00"; grade on the right), swipe to delete kept.
- [ ] **Step 3:** README: Today, tracking, + actions, scanner; test count; roadmap row.
- [ ] **Step 4: Run the full suite.** Expected: `TEST SUCCEEDED`. Check every tab in light, dark and one accessibility size.
- [ ] **Step 5: Commit** `git commit -m "Restyle Plan and Pantry to match Today"`.
