import Foundation

/// The stores a purchase can come from.
enum Stores {
    /// Offered to everyone. Stores the user adds show up after these.
    static let defaults = ["Walmart", "Kroger", "Food Lion", "Aldi", "Lidl", "Target"]

    /// Trims a typed name and uses the built-in spelling when it matches one ("walmart" → "Walmart").
    /// `nil` for a blank name.
    static func normalized(_ name: String) -> String? {
        let trimmed = name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !trimmed.isEmpty else { return nil }
        return defaults.first { $0.caseInsensitiveCompare(trimmed) == .orderedSame } ?? trimmed
    }

    /// The store of the most recent purchase that has one, else `fallback` (the store picked in setup).
    @MainActor
    static func lastUsed(in items: [PantryItem], fallback: String? = nil) -> String? {
        items
            .filter { $0.store != nil }
            .max { $0.boughtAt < $1.boughtAt }?
            .store ?? fallback
    }

    /// The store with the most purchases, else `fallback` (the store picked in setup). A tie goes to the
    /// one used most recently.
    @MainActor
    static func mostUsed(in items: [PantryItem], fallback: String? = nil) -> String? {
        var counts: [String: (count: Int, last: Date)] = [:]
        for item in items {
            guard let store = item.store else { continue }
            let seen = counts[store]
            counts[store] = ((seen?.count ?? 0) + 1, max(seen?.last ?? .distantPast, item.boughtAt))
        }
        return counts.max { ($0.value.count, $0.value.last) < ($1.value.count, $1.value.last) }?.key ?? fallback
    }

    /// The built-in stores, then any the user added, alphabetically.
    @MainActor
    static func choices(from items: [PantryItem]) -> [String] {
        let added = Set(items.compactMap(\.store)).subtracting(defaults)
        return defaults + added.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
}

/// The latest price the user paid for one product at one store.
struct StorePrice: Equatable, Identifiable {
    var store: String
    var price: Double
    var boughtAt: Date

    var id: String { store }

    /// The latest price at each store for this barcode, cheapest first.
    /// Empty for products without a barcode, since names aren't reliable enough to compare.
    @MainActor
    static func latest(barcode: String, in items: [PantryItem]) -> [StorePrice] {
        guard !barcode.isEmpty else { return [] }
        var latest: [String: StorePrice] = [:]
        for item in items where item.barcode == barcode && item.price > 0 {
            guard let store = item.store else { continue }
            if let seen = latest[store], seen.boughtAt >= item.boughtAt { continue }
            latest[store] = StorePrice(store: store, price: item.price, boughtAt: item.boughtAt)
        }
        return latest.values.sorted { ($0.price, $0.store) < ($1.price, $1.store) }
    }
}
