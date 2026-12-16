# Budget meal planner (design)

Agreed with Kevin on Dec 16, 2026: simple built-in meals with amounts now, smarter (AI) meals later;
the planner tries many weeks and keeps the best (approach 2); defaults below accepted ("thats fine").

## Why

CartCoach tells you which groceries give the most protein per dollar. The planner turns that into
"what do I actually eat this week" for people on a tight budget who need a lot of protein: students,
people who lift. Kevin's words: easy access, as quick and easy as possible, nobody gets confused, and
the app does all the work.

## Goals

- One screen, one decision: drag a weekly budget slider and tap **Make my plan**.
- The app picks 7 days of breakfast, lunch, dinner and a snack, with exact amounts, that stay within
  budget and hit the protein goal, then the calorie range.
- One shopping list for the week that matches what the plan costs at the register.
- Swap any meal in one tap for another at about the same cost.
- When the budget can't reach the goal, say so plainly with the budget that would.

## Non-goals (for this version)

- AI meals, cooking steps, photos of meals.
- Diet filters (vegetarian, allergies). *(my call: the built-in list mixes meat and non-meat meals; filters come later)*
- Per-store prices and linking pantry purchases to ingredients.
- Logging what you ate (that's the Today screen).

## Anti-goals (would make it a failure even if it works)

- Forms, setup wizards or more than one required decision before a plan appears.
- A plan that quietly goes over budget or misses protein.
- Pretending typical prices are your real prices.
- Health or diet claims. The app plans groceries; it doesn't give medical advice.

## What the user sees

**Home** gets a fourth choice, full width under the two tiles: **Plan my week**. With a saved plan it
reads "This week's plan · $38.20 · 152 g a day"; without one, "Pick a budget, get a week of meals".

**Plan setup** (first visit, or "Make a new plan"):

```
Plan my week
  Weekly budget                 $40
  ●━━━━━━━━━━━━○──────           $20 to $100, $1 steps
  Goals   150 g protein · 2,400–2,800 cal a day   (tap to change)
  [ Make my plan ]
```

- Budget, protein goal and calorie range are remembered. Defaults: $40, 150 g, 2,400–2,800.
- Changing goals is a small sheet with two steppers (protein 60–250 g in 5 g steps; calorie range
  as low and high, 1,400–4,000 in 100 steps). Never required.

**Plan** (after Make my plan, and on every later visit until a new plan is made):

```
Your week                          $38.20 of $40
  152 g protein a day · 2,610 cal a day
  [Mon][Tue][Wed][Thu][Fri][Sat][Sun]
  Breakfast  Eggs and toast            $0.95 · 26 g
             3 eggs, 2 slices bread
  Lunch      Chicken and rice bowl     $1.90 · 48 g
             200 g chicken thighs, 1 cup rice, 1 cup frozen broccoli
  Dinner     ...
  Snack      ...
  [ Shopping list ]        Make a new plan
```

- Days are Mon–Sun; the plan opens on today. *(my call)*
- Tap a meal → a sheet with up to 3 alternatives for the same slot, closest in cost first, each showing
  how the week's total and protein would change. Only alternatives that keep the list within budget and
  under the 3-times limit are offered. Picking one updates the plan and the list; checkmarks on list
  items that are still needed stay checked. *(my call)*
- Tapping Home's "Plan my week" opens the saved plan when there is one, setup when there isn't.
- When the budget is too low: the best plan under budget still shows, with a note at the top:
  "$25 gets you about 110 g a day. $34 reaches 150 g." Never a dead end.

**Shopping list**: whole packages to buy ("2 dozen eggs", "3 lb chicken thighs"), grouped by aisle
(Meat and eggs, Dairy, Grains and bread, Produce and frozen, Pantry), each with its typical price and
a checkbox. The header names the user's usual store (the store they pick most in Bought it), or no
store when they haven't picked one. Checkmarks are remembered until a new plan.

**Prices**: from the plan's toolbar. Every ingredient with its package and typical price, labeled
"Typical NRV price". Tap to set your own; yours is used from then on and marked "Your price".
Changing a price recalculates the current plan's costs but doesn't remake it. If that pushes the list
over budget, the header says "Over budget by $2.10" with a "Make a new plan" button. *(my call)*

## Rules

- **Cost = what you pay.** The budget is compared with the shopping list total: every ingredient's
  weekly amount rounded *up* to whole packages, times the package price. Per-meal costs shown on the
  plan use the per-unit price and are for comparison only; the header shows the list total.
- **Hard limits:** list total ≤ budget whenever any plan fits; a meal appears at most 3 times a week;
  each slot only uses meals made for it.
- **Order of what matters:** stay in budget, then reach protein (daily average, every day at least
  80% of the goal), then calories inside the range, then variety, then spend less.
- **Too-low budget:** show the best in-budget plan and the lowest budget that reaches the protein goal
  (found by planning with no budget and the cost as the thing to minimize, rounded up to the dollar).
  If that amount is above $100, still show it; if no plan under $20 exists at all, show the cheapest
  plan and say it's over budget. *(my calls)*
- **Same inputs, same plan** within a run: the planner takes a random seed; "Make a new plan" with the
  same budget uses a new seed, so it gives a different week.
- Fast: a plan in under 1 second on an iPhone, without freezing the screen.
- Works offline. No network at all.

## Built-in data

- **Ingredients (about 20):** each has a name, an aisle, a unit (egg, g, cup, slice, tbsp, ...), the
  package it's sold in ("dozen", "3 lb pack"), units per package, a typical package price, and
  protein and calories per unit. Typical prices are rough Walmart/Aldi prices in the New River Valley,
  late 2026, and are marked as estimates in the app. Staples: eggs, chicken thighs, chicken breast,
  ground turkey, canned tuna, canned black beans, dry lentils, rice, oats, bread, pasta, tortillas,
  peanut butter, Greek yogurt, milk, cottage cheese, cheese, frozen broccoli, frozen mixed vegetables,
  bananas.
- **Meals (at least 20, at least 4 per slot):** each has a name, the slots it fits, and its parts
  (ingredient and amount). Simple, cheap, high-protein, under 15 minutes. Examples: Eggs and toast,
  Overnight oats with yogurt, Chicken and rice bowl, Turkey chili, Tuna pasta, Bean and cheese
  burritos, Lentil curry with rice, Cottage cheese and banana, Peanut butter toast with milk.
- Kept in Swift code, not a downloaded file, so it's type-checked and tested.

## Approaches considered

1. **Cheapest protein first** (add the best protein-per-dollar meal until the goal is hit): simple,
   but the same two meals all week.
2. **Try many weeks, keep the best (picked):** build thousands of random weeks, score each against the
   rules above, keep the winner; Swap uses the same scoring. Fast enough on a phone, easy to improve,
   and AI meals can join the same meal pool later.
3. **A math optimizer:** the best possible answer, but iOS has none built in, and the "best" week is
   usually all beans.

## Builder notes (left to the builder)

- Scoring weights, number of tries, and any local improvement step after the random tries, as long as
  the rules and the 1 second limit hold. The seed makes tests repeatable.
- How the plan, goals, price overrides and checkmarks are stored (SwiftData or app storage), as long
  as they survive closing the app and old data still loads.
- Exact copy beyond what's quoted here, following the app's voice: short, plain, no exclamation marks.
- Visual style follows Home and Scan: system backgrounds, forest accent, the Brand button styles,
  `entrance` once on appear.

## Tests that must exist

- A feasible budget never produces a list over budget, and reaches the protein goal.
- No meal more than 3 times; each slot only gets its own meals.
- Shopping list rounds up to whole packages and its total matches the plan header.
- Too-low budget returns a plan under budget plus a "reaches the goal at $X" amount ≥ the budget.
- Same seed, same plan; different seed, (almost always) a different plan.
- A price override changes costs and the plan respects it.
- Every built-in meal's ingredients exist and every slot has at least 4 meals.
