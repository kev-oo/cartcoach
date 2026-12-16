# CartCoach

Hit your protein goals on a student budget. CartCoach tracks **protein, calories and dollars together**, starting at the grocery shelf: scan a product and it tells you how much protein each dollar buys.

> The Xcode project, targets and code still use the original working name, Fuel. Only what users see is called CartCoach.

## What it does today (v0.2)

- **Today**: the week as a row of days, what's left of today's calories, protein, carbs and fat as rings, and today's planned meals. Tap the circle on a meal when you eat it; the rings count down and the day's circle fills. Swipe the rings to see spending, protein per dollar, meals eaten and the weekly budget. Future days show what's planned.
- **The + button** opens four actions: scan a barcode, read a label, plan the week, or open the shopping list.
- **Scan a barcode** full screen with the iPhone camera, or type it in. Barcode and Food label modes, and three short tips the first time (and from the ? button).
- **Look it up** in [Open Food Facts](https://world.openfoodfacts.org), a free food database.
- **See the value**: grams of protein per dollar, an A–F grade, the cost of 30 g of protein (about a meal), and the share of calories from protein.
- **Read the numbers from photos**: point the camera at the Nutrition Facts panel to fill in protein, servings and calories, or at the shelf tag to fill in the price. Text recognition runs on the phone; the photo is never stored or sent anywhere.
- **Fix the label numbers**: the database is crowd-sourced and often missing "servings per container", so every number can be corrected from the package. Products that aren't in the database can be entered by hand.
- **Remembers what you entered**: scan something you've bought before and your last price and label numbers fill in, so a repeat purchase is one tap.
- **"Bought it"** saves the item to the **Pantry**, which ranks everything by protein per dollar and suggests better buys on the product screen.
- **Pick the store** with one tap (your last store is already selected, and you can add your own). Buy the same product at two stores and the product screen shows your latest price at each, like "$0.30 cheaper at Aldi than Walmart".
- **Plan my week**: drag a weekly budget and tap Make my plan. The app picks 7 days of simple high-protein meals that fit the budget, with a shopping list in whole packages, grouped by aisle. Swap any meal for one that still fits, tick items off as you shop, and set your own prices when they differ from the typical NRV ones. When the budget is too low for your protein goal, the plan says what budget would reach it. Planning runs on the phone in under a second.
- **Quick setup**: on first launch, one question per screen: your goal and weight (which set protein and calories), a weekly budget, your usual store, and a swipe deck of 20 foods (Like it or Not for me). It then builds your first week. Meals with a food you skip are never planned or offered as swaps. Change any of it later from the gear on Today.
- **Food stats**: the Plan tab shows the picked day's calories, protein, carbs and fat as rings against your daily aim (fat aims for 30% of calories, carbs fill the rest). Meals show as photo cards with their calories and macros, and the recipe, product and Today screens use the same icon cards.
- **Recipe pages**: tap a planned meal for its photo, time, cost at your prices, calories, protein, carbs and fat, ingredients and steps. **Start cooking** shows one step at a time in large text, keeps the screen on, and runs timers that keep going while you move between steps.

## Run it

Requirements: a Mac with Xcode 27 or newer. The project has no outside packages.

1. Open `Fuel.xcodeproj` in Xcode.
2. Pick an iPhone simulator and press **Run** (⌘R). The simulator has no camera, so use **Try a sample** or type a barcode. To try photo reading, drag a picture of a label or price tag onto the simulator to add it to Photos; `FuelTests/Fixtures` has two.
3. To scan for real, plug in your iPhone, choose it as the run destination, and in **Signing & Capabilities** pick your Apple ID as the team. Without a paid developer account, the app stays installed for 7 days at a time.

Run the tests with ⌘U, or from Terminal:

```bash
xcodebuild test -project Fuel.xcodeproj -scheme Fuel -destination 'platform=iOS Simulator,name=iPhone 17'
```

## How it's built

SwiftUI, SwiftData, VisionKit, Vision, PhotosUI, Swift Testing. iOS 18+, Swift 6 language mode, main-actor by default.

```
Fuel/
├─ App/            Entry point, tabs and the tab bar with the + button
├─ Models/         ProteinValue (the math), ValueGrade, FoodProduct, PantryItem (SwiftData), LabelReading, Stores and StorePrice
├─ Services/       Barcode cleanup, FoodLookup protocol, Open Food Facts client and parser
│  └─ TextRecognition/  TextReader (Vision), row grouping, nutrition label and price tag parsers
├─ Features/
│  ├─ Today/       TodayScreen (day strip, rings, meals), WeekStripView, TodayMealRow, ActionGrid, EatenMeal (SwiftData)
│  │  └─ Logic/    DayLog (eaten, left, over) and WeekStrip (Monday-first days)
│  ├─ Home/        HomeSummary: best buy, WeekSummary (last 7 days of spending)
│  ├─ Scan/        ScanSheet (full-screen scanner), ScanTips, ScanModel (state), BarcodeScannerView (camera), Viewfinder
│  ├─ Product/     ProductScreen, LabelDraft (the editable label numbers), LabelPhotoModel, CameraPicker, StorePicker
│  ├─ Planner/     PlannerScreen (the Plan tab), setup, week, recipe, cooking, swap, goals, shopping list and prices screens, SavedPlan and PriceOverride (SwiftData)
│  │  └─ Logic/    Ingredients and meals, recipes, PriceBook, WeekPlan, ShoppingList, MealPlanner (the search), PlanText, RecipeFacts
│  ├─ Setup/       SetupFlow (first launch), its screens and swipe deck, Settings and Foods
│  │  └─ Logic/    FoodPrefs (likes and dislikes), SetupGoal (goal math), SetupText, FoodDeckState, FoodPhotos
│  └─ Pantry/      PantryScreen (best buy, then everything ranked), PantryRow
├─ DesignSystem/   Brand colors, button styles and motion, food stat cards and rings, page wash and round buttons, grade colors and badge, number formatting
└─ Support/        Preview data and sample barcodes
FuelTests/         152 tests: math, grades, barcodes, parsing, label form, scan flow, photo reading, home, stores, meal planner, recipes, setup, food choices, daily macros and the eaten log
└─ Fixtures/       A nutrition label and a shelf tag, read end to end by real Vision
Design/            App icon sources (SVG: light, dark, tinted) and svg2png.swift to re-export them
```

To change the icon, edit the SVGs in `Design/`, then export each at 1024 px into `Fuel/Assets.xcassets/AppIcon.appiconset` (the light one without transparency):

```
swift Design/svg2png.swift Design/AppIcon.svg Fuel/Assets.xcassets/AppIcon.appiconset/AppIcon.png 1
swift Design/svg2png.swift Design/AppIcon-Dark.svg Fuel/Assets.xcassets/AppIcon.appiconset/AppIcon-Dark.png 0
swift Design/svg2png.swift Design/AppIcon-Tinted.svg Fuel/Assets.xcassets/AppIcon.appiconset/AppIcon-Tinted.png 0
```

Decisions worth knowing:

- **The math has no UI.** `ProteinValue` and `ValueGrade` are plain structs, so they're fully tested and reusable on future screens.
- **The food source is swappable.** Screens talk to the `FoodLookup` protocol, not Open Food Facts directly. Tests and previews use a stand-in, and another source (like Kroger's product API) can be added later.
- **Network and parsing are separate.** `OpenFoodFactsParser` is tested with saved JSON, including messy real-world data (numbers as text, per-100 g values only, missing fields).
- **Barcodes are cleaned before any lookup.** UPC-A, UPC-E and EAN codes are normalized and check-digit validated, so typos never hit the network.
- **Saved data is copied, not re-fetched.** Pantry items keep the user's corrected numbers and work offline.
- **Photo reading is text in, numbers out.** `VisionTextReader` turns a photo into rows of text; the parsers are plain functions tested on real OCR output (split rows, a zero read as the letter O, footnotes that mention calories and protein).
- **The planner tries thousands of weeks.** Half are drawn from small menus, since weeks that share ingredients waste fewer packages. The best few are improved one swap at a time. The budget is a hard limit, then protein, calories, variety and spend, in that order. Meals and typical prices are built in, so it works offline.
- **Price tags get several looks.** Vision often skips the big price on a shelf tag and reads raised cents oddly ("$297", "$2°"). If the whole photo shows no clear price, the app reads five zoomed-in parts and they vote: prices with cents beat whole dollars, then the most votes, then the tallest text.

## Roadmap

| Step | Feature |
|---|---|
| Done | Read the Nutrition Facts panel and shelf price tag from a photo, remember past entries |
| Done | Home tab; pick the store when you buy, and compare prices across stores |
| Done | Budget meal planner in its own Plan tab: weekly budget slider, meals that hit your protein, shopping list |
| Done | Recipe pages with photos, macros, steps and a step-by-step cooking mode |
| Done | Quick setup with goal, weight, budget, store and a swipe deck of food likes and dislikes |
| Done | Today tab with rings, a day strip and Ate it tracking; the + actions; full-screen scanner |
| Next | Phone-only add-ons: receipt scan, Live Activity, Apple Health, Compare, widget |
| | Snap a meal: AI estimates the macros; pantry items price home meals automatically |
| | Home-screen widget: protein left today, dollars left this week |
| | TestFlight beta with 10–20 testers |
| Later | Menu scanning, Apple Health |

## Credits

Nutrition data from [Open Food Facts](https://world.openfoodfacts.org), available under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/). The app credits it wherever its data appears.

Meal photos are free photos from [Unsplash](https://unsplash.com), used under the [Unsplash License](https://unsplash.com/license). Each recipe page names its photographer; the full list with links is in `Design/meal-photos.json`. The food photos in setup are Unsplash photos too, credited on each card and listed in `Design/food-photos.json`.
