# Store picker (design)

Approved by Kevin on Dec 16, 2026 ("yes" to the store picker as described).

## Why
CartCoach saves price and nutrition when you tap Bought it, but not where you bought it.
Knowing the store lets the app compare the same product across stores now, and gives the
budget meal planner (next project) real prices per store.

## What the user sees
- **Product screen:** a "Store" row of chips (Walmart, Kroger, Food Lion, Aldi, Lidl, Target,
  any store you added, and "Other"). Your last store is already selected, so Bought it stays
  one tap. Tapping the selected chip clears it. "Other" asks for a name.
- **Pantry:** each item shows its store after the price and protein ("$1.48 · 18 g protein · Walmart").
- **Price at other stores:** on a product you've bought at two or more stores, a section lists
  your latest price at each store, cheapest first, with "$0.30 cheaper at Aldi".

## Rules
- The store is optional. Items bought before this change have no store and show none.
- Typed names are trimmed; a name that matches a built-in store in any case uses the built-in
  spelling ("walmart" → "Walmart"). Blank names are ignored.
- Comparisons use only items with the same non-empty barcode, and only each store's latest price.
- No network, no store locations, no chains list beyond the six defaults.

## Approaches
- **Chips in the product form (picked):** one tap, visible, preselected.
- A sheet after Bought it: an extra step every purchase.
- Location-based store detection: needs permission and is wrong in strip malls. Later, maybe.

## Non-goals
Store addresses, store hours, sales prices, syncing.
