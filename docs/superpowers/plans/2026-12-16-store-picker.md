# Store Picker Implementation Plan

**Goal:** Save which store each purchase came from and compare prices across stores.
**Spec:** docs/superpowers/specs/2026-12-16-store-picker-design.md
**Tech:** SwiftUI, SwiftData (optional property, automatic lightweight migration), Swift Testing.

## Review Focus
- Existing pantries upgrade without data loss (new property is optional, defaults to nil).
- "walmart " and "Walmart" are one store, not two chips.
- Products without a barcode never show a price comparison.
- An older, higher price at the same store doesn't count against it.
- Large text: chips scroll sideways instead of clipping.

### Task 1: Store logic (Fuel/Models/Stores.swift, FuelTests/StoreTests.swift)
- `PantryItem.store: String?`, init gains `store: String? = nil`.
- `enum Stores`: `defaults`, `normalized(_:) -> String?`, `lastUsed(in:) -> String?`,
  `choices(from:) -> [String]` (defaults, then stores you added, alphabetical, no duplicates).
- `struct StorePrice { store, price, boughtAt }` and
  `StorePrice.latest(barcode:in:) -> [StorePrice]` (latest per store, cheapest first, empty for "").
- Tests for each rule above, written first.

### Task 2: UI
- `StorePicker` chips + "Other" alert in Features/Product; ProductScreen selects the last store
  on appear and saves it.
- "Price at other stores" section when `latest` has two or more stores.
- PantryRow shows the store.
- Build, all tests, simulator check (light, dark), README.
