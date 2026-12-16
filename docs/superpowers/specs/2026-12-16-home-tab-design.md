# Home tab: a welcoming first screen

## Intent
When someone opens CartCoach, greet them and let them pick what they want to do today, instead of landing on the camera. The app should feel friendly and make its three jobs obvious on first open.

## Approaches
- **Home tab, first of three (picked).** Always there, opens first every launch, and later becomes the roadmap's Today screen (rings, goals, streak), so nothing is thrown away.
- **Launch-only welcome.** Shows once per open, then disappears into the Scan tab. Kevin chose against it: you can't get back to it, and it would be replaced when Today ships.
- **Header on the Scan screen.** Cheapest, but the camera still dominates and it can't grow into Today.

## Design
- Tabs: **Home** (house), **Scan**, **Pantry**. Home is selected on launch.
- Header: a time-of-day greeting ("Good morning" 5:00–11:59, "Good afternoon" 12:00–16:59, "Good evening" otherwise), the date underneath ("Tuesday, December 16"), then "What's the plan today?"
- Three large choices, one tap each:
  1. **Shopping now**, "Scan a product to grade it" → switches to the Scan tab.
  2. **See my best buys**, shows the real best pantry item ("Fage Total · 12 g per $1"), or "Nothing bought yet" → switches to the Pantry tab.
  3. **Add from a label**, "No barcode? Snap the label" → opens the product form (no barcode) inside Home, where Read label / Read price already work.
- Style follows the Scan redesign: neutral surfaces, forest accent, line icons, one fade-in on open (Reduce Motion respected), no confetti.

## Goals, non-goals, anti-goals
- Goal: friendly first open; every choice works today.
- Non-goal: meal logging, goals, rings, streaks (the later Today screen).
- Anti-goal: buttons for features that don't exist; a cheesy or busy splash.

## Constraints and builder notes
- Products added without a barcode have an empty barcode. The form must not prefill from another barcode-less item, and "better buys" must not merge all barcode-less items into one (use the name as the key when there is no barcode). Builder's call.
- Greeting and best-buy selection are pure functions with tests.
