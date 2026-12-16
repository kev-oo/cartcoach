# Quick setup and food likes — design

Kevin's choices on Dec 16, 2026: start the 2.0 layout with the setup ("Start the setup"), pick foods with swipe cards ("Swipe cards"), and show food photos on the cards ("Food photos"). The swipe idea came from the Panby app. We take the feature, not Panby's look.

## Why

New users land on Home today with nothing about them known. The budget is asked only on the Plan tab, and protein and calories are number steppers behind "Goals", so people need to know their macros. Kevin wants the app to do the work so nobody gets confused. The setup gets a new user to a personal plan in about a minute, without knowing macros, and the planner never gives them a meal they won't eat.

## Goals

- On first launch, a short setup asks for a goal, body weight, weekly budget, usual store, and food likes and dislikes, then makes their first week.
- CartCoach works out protein and calories from the goal and weight.
- The planner never plans a meal that has a disliked food, and leans a little toward liked foods.
- Everything can be changed later.

## Non-goals

- The new tab layout (Today, Shop, Plan, Insights), the Today ring and Insights. Those are the next parts of 2.0.
- Accounts, sign-in or syncing.
- Allergy guarantees. Dislikes are preferences; the copy never claims allergy safety.
- Household size or cooking for more than one.

## Anti-goals

- A long questionnaire. Setup stays on 5 short screens, and the food deck can be skipped.
- Asking people for numbers they don't know (macros). The goal and weight are enough; exact numbers stay in the Goals sheet for people who want them.
- Medical-sounding advice. The aims are labelled as starting points.
- Panby's look. CartCoach keeps forest and gold, quiet cards, system backgrounds.

## Approaches considered

For picking foods:
- **Swipe cards (chosen by Kevin):** one food at a time. Fun and familiar; takes about 30 seconds for 20 foods.
- **Tap a grid:** all foods on one screen, tap the ones you don't eat. About 5 seconds, less playful.

For what the cards show:
- **Food photos (chosen by Kevin):** one card per ingredient with a real photo. A dislike covers every meal with that food, including meals added later. Needs 20 more free Unsplash photos (about 2–3 MB).
- **Meal photos:** uses photos already in the app, but dislikes are per meal and don't carry to new meals.
- **Drawn cards:** a name and an icon. No downloads, but most cards would be just a name.

## The design

**Who sees it:** anyone opening the app with setup not done. People who already made a plan (a saved plan exists) skip it, and their budget and goals carry over. Setup can be opened again from Settings.

**Screens** (one at a time, a progress bar at the top, Back on every screen after the first):

1. **Goal:** "What are you working toward?" Three cards:
   - Build muscle: high protein, a little extra food
   - Lose fat, keep muscle: high protein, fewer calories
   - Eat well for less: balanced meals, lowest cost

   Below them, your weight in pounds (90–400, starting at 170), and a live line: "We'll aim for 150 g protein and 2,700 calories a day." With the note "A starting point. Change it any time."
2. **Budget:** "Weekly food budget", the same drag slider as the planner, starting at $55.
3. **Store:** "Where do you shop most?" Tap one of the built-in stores, or Skip.
4. **Foods:** "Swipe the foods you like." A deck of 20 food cards, each a photo with the food's name. Swipe right means Like it, swipe left means Not for me. Two buttons under the card do the same for people who'd rather tap, and Undo takes back the last card. "Skip the rest" ends the deck early; unswiped foods count as neutral. A counter shows "8 of 20".
5. **Done:** a short summary ("150 g protein · 2,700 cal · $55 a week · Walmart · 3 foods you skip") and **Build my week**, which makes the plan and opens the Plan tab on it.

**How the aims are worked out** (per pound of body weight, then rounded: protein to the nearest 10 g, calories to the nearest 100, then clamped to the Goals sheet's ranges):

| Goal | Protein | Calories | Calorie range for the planner |
|---|---|---|---|
| Build muscle | 0.9 g | 16 | aim − 200 to aim + 200 |
| Lose fat, keep muscle | 1.0 g | 12 | aim − 200 to aim + 200 |
| Eat well for less | 0.7 g | 14 | aim − 200 to aim + 200 |

At 170 lb, Build muscle gives 150 g and 2,700 calories, matching the 2.0 mockup.

**Food likes in the planner:**
- A meal with any disliked food is never planned, never offered as a swap.
- Liked foods are a tie-breaker: among weeks that are otherwise about equal, the one with more liked foods wins. A like never pushes a week over budget or under the protein goal.
- If dislikes leave a meal time (breakfast, lunch, dinner or snack) with **no** meals, the Done screen says which one and asks you to keep one of the foods it needs ("Every breakfast has eggs, oats, bread or cottage cheese. Keep one?"), with the choices listed. Build my week waits until that's fixed.
- If a meal time is left with only 1 or 2 meals, the Done screen notes "You'll see the same breakfast most days" and lets you go on.

**Usual store:** used where the app already guesses a store. The shopping list's "Your usual store" and the store picker when you buy start from it until you've bought things; after that, what you actually buy wins, as today.

**Settings:** a gear on Home opens Settings, with Goal and weight, Budget, Store, and Foods ("3 you skip, 5 you like"), each opening the same screen as in setup. "Run setup again" is at the bottom. The planner's Goals sheet stays for exact numbers.

**Data:** all on the phone. Weight is never sent anywhere. Goal, weight, store and food choices are small settings next to the planner's existing ones.

**Photos:** 20 free Unsplash photos of the single foods, each showing the food as you'd buy or use it, credited on its card, resized to about 800 px, and listed in Design/food-photos.json. Kevin approves the list before anything is downloaded.

**Copy:** short, plain, no exclamation marks. "Not for me", not "Dislike".

## Calls made while writing this up (Kevin to check)

- **The goal only sets the numbers.** "Eat well for less" means lower protein and calories, so the planner naturally spends less; it doesn't change how the planner weighs cost.
- **Editing foods later is a list, not the deck.** Settings → Foods lists all 20 with a three-way choice (Like it, Neutral, Not for me), plus "Swipe again" to redo the deck.
- **A saved plan doesn't change on its own.** If you change foods after planning, the current week stays as it is, and Settings says "Make a new plan to use these". Swaps already follow the new choices.
- **The deck order** is the catalog's aisle order (meat and eggs first), so similar foods sit together.
- **The store screen** offers the built-in stores only; adding your own store still happens when you buy something, as today.
- **People with pantry items but no saved plan** see setup on their next launch, since they haven't set a budget or goals yet.

## Left to the builder

- How the weight is entered (a slider, a stepper or a wheel).
- Card size, tilt while dragging, and the exact swipe threshold.
- The exact size of the likes tie-breaker, within the rule above.
- Which stock photo fits each food, for Kevin's approval.

## Look (added Dec 16, 2026)

Kevin shared screenshots of a calorie app's onboarding as the look to follow. The setup takes its form from them, not its branding or claims:

- A welcome screen first: three meal photos fanned out, one with its real protein and cost, the line "Hit your protein on a grocery budget" and a Get started pill.
- One question per screen: a round back button beside a thin progress bar, a large heading with a gray line under it, bordered cards with an icon in a soft circle and a radio, and a dark pill Continue pinned to the bottom (gray until it can be used). Skip sits under it as a plain word.
- Weight and budget are picked on a sideways ruler under a big readout. The goal and the weight get separate screens, followed by a "Your daily aim" screen with the protein and calories.
- The summary is a card of checked rows. Build my week opens a screen that counts to 100% and ticks off what the planner does, then opens the Plan tab.
- The setup uses the system font and near-black buttons, like the screenshots; the rest of the app keeps its rounded font and forest buttons. The building bar is forest.
- No exclamation marks, no sign-in, no claims the app can't back up.
