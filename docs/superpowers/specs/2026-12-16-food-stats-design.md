# Food stats look

Approved by Kevin on Dec 16, 2026 ("Run with it").

## Intent

Kevin wants every place CartCoach shows food numbers to look like the stats in Cal AI's app (two screenshots he sent): numbers on white cards with a soft shadow, each with a small icon in a tinted circle, progress rings with the icon in the middle, and meal rows with a photo on the left and small macro icons under the name. He wants the app to feel more polished. We copy the form only, never their colors, branding or wording.

## What changes

- **Plan tab, under the day chips:** a wide calorie card with a ring ("2,446" big, "Calories planned", "of 2,800 a day"), then three small ring cards for protein, carbs and fat ("164 g", "Protein", "of 160 g"). They show the selected day's planned meals against the daily aim, and change when a day is picked. There is no food log, so nothing says "left".
- **Meal rows on the Plan tab:** a card per meal. Photo on the left (88 pt, rounded, cropped). On the right: slot name and price on one line, the meal name, then calories with a flame, then protein, carbs and fat with their icons. The ingredient text line goes away (the recipe page has it).
- **Recipe page:** the four flat tiles become a 2×2 grid of stat cards (icon circle, label, value).
- **Home, "This week":** three small stat cards: Spent, Protein, Per $1.
- **Product page:** the detail lines under the grade become small stat cards: protein per $1, cost per 30 g meal, protein in the container (only those that exist).
- **Pantry rows:** the grams per $1 number gets the protein icon in front.
- **Swap sheet:** each option shows the same calorie and macro icons as the meal rows.

## Rules

- Icons from SF Symbols: calories `flame.fill`, protein `dumbbell.fill`, carbs `leaf.fill`, fat `drop.fill`, money `dollarsign`.
- Colors: protein forest (the accent), carbs gold (`Brand.gold`), fat a muted blue, calories near-black (primary). Icon circles use the color at about 14% opacity behind the icon in full color.
- Cards: white (system background) with a hairline and a soft neutral shadow in light mode; secondary system background, no shadow, in dark mode. 20 pt corners for big cards, 16 pt for small ones.
- Aims: protein from the goals; calories the middle of the calorie range; fat 30% of calories (÷ 9); carbs whatever calories are left after protein and fat (÷ 4), never below 0.
- Rings fill to planned ÷ aim, capped at full. Each ring card reads as one VoiceOver element ("Protein, 164 grams, aim 160 grams").
- Numbers use tabular digits. Accessibility sizes: the small ring row and the recipe grid fall back to fewer columns.
- No change to the planner, the setup or any saved data.

## Approaches

1. **Shared components plus a small macro helper (chosen).** One file of card views (stat card, ring card, macro chips, card surface) used by every screen, and one tested pure helper for day totals and aims. Consistent everywhere and the later Today tab can reuse it.
2. Restyle each screen in place. Faster for one screen, but the look drifts between screens and the Today tab would copy it again.
3. Wait and build it only with the Today tab. Kevin asked for it throughout the app now.

## Left to the builder

Exact paddings on the 4 pt grid, the fat blue's exact value, and the ring line width.
