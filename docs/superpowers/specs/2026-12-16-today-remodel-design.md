# Today remodel: Cal AI style across the app

Asked for by Kevin on Dec 16, 2026, with 11 Cal AI screenshots: "Remodel it to look like this style. Make it very similar and clean looking." On whether to track what you eat: "whichever makes it stand out". Builds on the food stats branch (`food-stats`, not merged yet).

## Intent

Kevin wants CartCoach to look and flow like Cal AI: a Today screen with a row of day circles, a big calorie ring card and three macro ring cards, a meals list, a floating black + that opens a grid of actions, a full-screen camera with mode buttons and short tip pages, and clean white list rows. It should feel as polished as theirs. What makes CartCoach stand out is that the rings come from a plan you can afford: you tick off the planned meals you eat, the rings count down what's left, and a second page shows the money side (spent this week against the budget, protein per dollar).

We copy their form, not their brand: no Cal AI name, apple logo, holiday decorations, streak flame, photos of people, "AI" claims or their exact wording.

## Goals

- Today replaces Home as the first tab.
- Light tracking: an "Ate it" button on each of today's planned meals. Rings say "left" (or "over").
- One look across the app: soft gray-white background, white cards, very light shadows, black pill buttons, the system font (not rounded), big bold numbers over small gray labels.
- A floating + button for actions; Scan stops being a tab.

## Non-goals

- No food search or free-form logging (their Log Food list). No AI meal scan.
- No widget and no Apple Health in this step (they stay on the roadmap as phone-only add-ons).
- No change to the planner's math, setup questions or saved prices.

## Anti-goals

- A copy of Cal AI's branding or a screen someone could mistake for their app.
- Losing anything that works today: barcode lookup, typed barcodes, label reading, sample products in debug builds, Settings, Best buys.

## Approaches

1. **Remodel with light tracking (chosen, Kevin: "whichever makes it stand out").** Today shows eaten-vs-aim rings that count down; the plan feeds the meal list. The money page is ours alone.
2. Look only, rings show what's planned. Less work, but the rings never move during the day, so Today feels static next to theirs.
3. Full tracker with a food database. Matches their app most, but it's a different product and roughly triples the work.

## The design

### Look (whole app)

- Font: system default design everywhere (drop `.rounded`). Titles bold, numbers semibold with tabular digits.
- Background: a soft cool gray-white wash at the top of Today and Plan that fades to the system background. Plain system grouped background behind lists.
- Cards: the existing `statCard()` surface (white, hairline, light shadow; raised gray in dark mode).
- Primary buttons: near-black capsule, 56 pt, white text (the setup's ink button). The old forest primary button goes. Secondary buttons: white capsule with a hairline.
- Colors: chrome is black, white and grays. Forest stays for protein, gold for carbs, the fat blue for fat, black for calories. The app icon mark and "CartCoach" sit top left.

### Today tab

From top to bottom:

1. **Header:** brand mark + "CartCoach" (bold, title size). On the right two white pills: a spend pill (gold dollar icon + this week's spend, opens Pantry) and a round gear button (opens Settings).
2. **Week strip:** Mon to Sun of this week (the plan's week). Each day: short weekday name over a circle with the date. Days before today with nothing eaten have a dashed circle; days with meals eaten show a ring filled by calories eaten ÷ calorie aim; future days are faded. The selected day sits on a white rounded card. Tapping a day shows that day below.
3. **Stats pager** (page dots under it):
   - Page 1: wide card, big number "1,790" with "Calories left" (or "Calories over" when past the aim), black ring of eaten ÷ aim with the flame in the middle. Below, three ring cards: "112 g / Protein left", "Carbs left", "Fat left".
   - Page 2: three small cards (Spent this week, Protein per $1 this week, Meals eaten today "2 of 4"), then a wide "Weekly budget" card: "$38.20 of $50" with a thin progress bar and one line of explanation.
4. **Today's meals** (their "Recently uploaded"): heading plus the selected day's four planned meals as photo cards (the food stats meal row) with a round "Ate it" button on the right: a + in a white circle, which becomes a filled black check once eaten. Tapping the card opens the recipe. Eaten meals show "Eaten 12:40 PM" under the name.
5. **Empty states:** no plan yet: a white card with a stacked-card drawing made of meal photos and "Make your first plan" (black button, goes to the Plan tab). A future day: the rings show the plan for that day as "planned" and the Ate it buttons are hidden.

### Tracking rules

- Ate it stores one record per date and meal slot: the date (start of day), the slot, the meal id, the time, and the meal's calories, protein, carbs, fat and cost at that moment, so later swaps don't change history.
- Tapping again removes it. Only today and earlier days can be ticked.
- "Left" = aim − eaten, never shown below 0; past the aim the label becomes "over" with the amount over.
- Aims come from the goals the same way as the food stats work (calories mid-range, fat 30%, carbs fill the rest).

### Floating + and actions

- The tab bar has Today, Plan and Pantry, plus a separate round black + at its trailing end (iOS 26's separate trailing tab slot). Tapping it never switches tabs; it dims and blurs the screen and shows a 2×2 grid of white tiles, icon over label: Scan barcode, Read a label, Plan my week, Shopping list. The + turns into ×.
- Read a label opens the existing new-product screen; Plan my week switches to Plan; Shopping list opens the current plan's list (or Plan if there is none).

### Scanner

- Scan barcode opens a full-screen camera sheet: dark camera view, round close (×) top left and help (?) top right, white corner brackets, and at the bottom a row of mode buttons, "Barcode" and "Food label", the selected one white. In Food label mode a white shutter and a photo-library button appear.
- Without a camera (simulator), the sheet shows the typed barcode field and, in debug builds, the sample products, styled in the same dark sheet.
- The first time, and from the ? button, tip pages come first (page dots, black Next button): "Get the best scan" (Hold the barcode flat, Use good light, Fill the frame), "See the value" (We grade protein per dollar, Higher grades get more protein for your money, Tap Bought it to track spending), "No barcode?" (Snap the nutrition label, Or type the numbers in) with "Scan now". Each page has one of our food photos on top, fading into white, credited like the others.

### Other screens

- **Plan:** bold "Your week" title on the same wash; the day chips become the week strip from Today (without eaten rings). Rings and meal cards stay as built.
- **Pantry:** bold title, a white search-style header line "Most protein per dollar first", and each item a white rounded row like their Log Food rows: name, a gray line with the protein icon and "18 g per $1 · $5.00", and the grade circle on the right.
- **Home's old tiles:** Best buys lives on as Pantry's top row (it's already sorted by protein per dollar); Add from a label moves to the + grid; the shopping card's Scan moves to the + grid.
- **Spend numbers** use the existing last-7-days purchase total (Bought it), labeled "last 7 days".
- **Product, Recipe, Settings, Shopping list:** pick up the new buttons, font and background with no layout change.

## Left to the builder

Exact paddings on the 4 pt grid, the wash colors, blur strength, the tip-page photos chosen, and the empty-state drawing. If iOS 26's separate trailing tab can't stay unselected cleanly, an overlay button in the same place is fine.
