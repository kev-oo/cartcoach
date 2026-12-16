import Foundation

/// The Home tab's greeting, by time of day.
enum Greeting {
    /// "Good morning" 5:00–11:59, "Good afternoon" 12:00–16:59, "Good evening" otherwise.
    static func text(at date: Date, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        default: "Good evening"
        }
    }
}

@MainActor
extension PantryItem {
    /// Most protein per dollar first. Items without a value (no price or no protein) go last.
    static func ranked(_ items: [PantryItem]) -> [PantryItem] {
        items.sorted { ($0.value.gramsPerDollar ?? 0) > ($1.value.gramsPerDollar ?? 0) }
    }

    /// The item with the most protein per dollar, or `nil` if nothing has a value yet.
    static func bestBuy(in items: [PantryItem]) -> PantryItem? {
        ranked(items).first { $0.value.gramsPerDollar != nil }
    }
}

/// What the user bought in the last seven days (today and the six days before).
struct WeekSummary: Equatable {
    var itemCount = 0
    var spent: Double = 0
    var protein: Double = 0

    /// Protein per dollar across everything bought this week, `nil` until there's spending and protein.
    var gramsPerDollar: Double? {
        guard spent > 0, protein > 0 else { return nil }
        return protein / spent
    }

    @MainActor
    static func lastSevenDays(_ items: [PantryItem], now: Date = .now, calendar: Calendar = .current) -> WeekSummary {
        guard let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) else { return WeekSummary() }
        return items
            .filter { $0.boughtAt >= start && $0.boughtAt <= now }
            .reduce(into: WeekSummary()) { week, item in
                week.itemCount += 1
                week.spent += item.price
                week.protein += item.value.totalProtein
            }
    }
}
