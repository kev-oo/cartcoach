# Recipe pages — design

Approved by Kevin on Dec 16, 2026: he chose real food photos ("Real food photos") for the design proposed in chat. The idea came from the Panby app. We take its features, not its look.

## Why

A planned meal today is a name, ingredients and a cost. The next question is "how do I cook this?". Recipe pages answer it. They also show the macros Panby shows, plus what only CartCoach knows: the cost at your prices and the protein per dollar. This is the "more advanced meals" step Kevin asked for when the planner started.

## Goals

- Tapping a meal in Your week opens its recipe.
- Every built-in meal (20) has a photo, a cooking time, steps, and calories, protein, carbs and fat.
- A Start cooking mode walks through the steps one at a time.

## Non-goals

- Importing recipes from videos or links (Kevin: skip for now).
- Changing servings, cooking for a household, saving favorites, user-written recipes.
- Timer notifications when the app is in the background.

## Anti-goals

- Copying Panby's look: no bright colored macro tiles, emoji tags or rotated cards. CartCoach keeps forest and gold, quiet cards and system backgrounds.
- Photos that promise something different from the recipe, like salmon for a chicken bowl. Each photo shows the same kind of dish.

## Approaches

- **Real food photos (chosen):** free-license stock photos (Unsplash or Pexels, both allow free use in apps), resized and bundled with the app, each credited on its recipe page. They look appetizing, but a photo can differ in small ways from the recipe, and they add a few MB to the app.
- **No photos:** a header with the meal name and an icon. Faster and always accurate, but less appetizing.
- **Generated images:** match each recipe exactly, but look artificial and rely on a tool's quality. Not chosen.

## The design

**Recipe page** (pushed from a meal row in Your week):
- The photo across the top, with a small credit line under it ("Photo: Name, Unsplash").
- The meal name, then one facts line: "15 min · 1 serving · $1.73 at your prices". It says "typical NRV prices" when the user hasn't set any of their own.
- Four quiet tiles for calories, protein, carbs and fat. Protein is the one in the accent color. Below them: "35 g protein per $1".
- An Ingredients / Steps switch.
  - Ingredients: "3 eggs", "2 slices bread", each with a checkmark when it's ticked off on the shopping list.
  - Steps: numbered, each with its timer if it has one.
- Bottom buttons: **Swap** (quiet, opens the existing swap sheet) and **Start cooking** (primary).

**Start cooking** (full screen):
- One step per screen in large text, "Step 2 of 5", Back and Next. The last step shows Done.
- The screen stays on while this is open.
- A step with a time ("Simmer 20 min") gets a Start timer button that counts down on screen and buzzes when it ends. If you leave the step, the timer keeps going for that step.

**Data:**
- Each ingredient gains carbs and fat per unit, from standard USDA values for the same item.
- Each meal gains a time in minutes and 2–6 short steps, written in plain words with the meal's own amounts. Some steps have a timer.
- Photos are named `meal-<id>`, resized to 1200 px wide JPEG, and credited.

**Rules:**
- Macros are per serving, the same serving the planner plans.
- Each ingredient's calories must roughly match 4 × protein + 4 × carbs + 9 × fat, within 20%, so the data can't drift.
- Copy: short, plain, no exclamation marks.

## Left to the builder

- The exact layout of the tiles and the switch.
- Which stock photo fits each meal. Kevin approves the downloads before they happen.
