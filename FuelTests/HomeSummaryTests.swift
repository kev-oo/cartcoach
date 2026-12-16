import Foundation
import Testing
@testable import Fuel

struct GreetingTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    private func at(_ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: hour, minute: minute))!
    }

    @Test func greetingBoundaries() {
        #expect(Greeting.text(at: at(0, 0), calendar: calendar) == "Good evening")
        #expect(Greeting.text(at: at(4, 59), calendar: calendar) == "Good evening")
        #expect(Greeting.text(at: at(5, 0), calendar: calendar) == "Good morning")
        #expect(Greeting.text(at: at(11, 59), calendar: calendar) == "Good morning")
        #expect(Greeting.text(at: at(12, 0), calendar: calendar) == "Good afternoon")
        #expect(Greeting.text(at: at(16, 59), calendar: calendar) == "Good afternoon")
        #expect(Greeting.text(at: at(17, 0), calendar: calendar) == "Good evening")
    }
}

@MainActor
struct BestBuyTests {
    private func item(_ name: String, price: Double, protein: Double, servings: Double = 1) -> PantryItem {
        PantryItem(
            product: FoodProduct(barcode: name, name: name),
            value: ProteinValue(price: price, proteinPerServing: protein, servingsPerPackage: servings, caloriesPerServing: nil)
        )
    }

    @Test func bestBuyPicksHighestValue() {
        let yogurt = item("Yogurt", price: 1.50, protein: 18)        // 12 g per $1
        let beans = item("Beans", price: 1.00, protein: 7, servings: 3.5) // 24.5 g per $1
        #expect(PantryItem.bestBuy(in: [yogurt, beans])?.name == "Beans")
        #expect(PantryItem.ranked([yogurt, beans]).map(\.name) == ["Beans", "Yogurt"])
    }

    @Test func bestBuyIgnoresItemsWithoutValue() {
        let free = item("Free sample", price: 0, protein: 10)
        #expect(PantryItem.bestBuy(in: [free]) == nil)
    }

    @Test func bestBuyOfEmptyIsNil() {
        #expect(PantryItem.bestBuy(in: []) == nil)
    }
}

@MainActor
struct WeekSummaryTests {
    private let calendar = Calendar(identifier: .gregorian)
    private let now = Date(timeIntervalSince1970: 1_797_400_000)  // Dec 2026

    private func item(price: Double, protein: Double, daysAgo: Int) -> PantryItem {
        PantryItem(
            product: FoodProduct(barcode: "\(price)", name: "Item"),
            value: ProteinValue(price: price, proteinPerServing: protein, servingsPerPackage: 1, caloriesPerServing: nil),
            boughtAt: calendar.date(byAdding: .day, value: -daysAgo, to: now)!
        )
    }

    @Test func countsOnlyTheLastSevenDays() {
        let items = [item(price: 2, protein: 30, daysAgo: 0), item(price: 4, protein: 60, daysAgo: 6), item(price: 9, protein: 10, daysAgo: 8)]
        let week = WeekSummary.lastSevenDays(items, now: now, calendar: calendar)
        #expect(week.itemCount == 2)
        #expect(week.spent == 6)
        #expect(week.protein == 90)
        #expect(week.gramsPerDollar == 15)
    }

    @Test func emptyWeekHasNoValue() {
        let week = WeekSummary.lastSevenDays([item(price: 3, protein: 20, daysAgo: 30)], now: now, calendar: calendar)
        #expect(week.itemCount == 0)
        #expect(week.gramsPerDollar == nil)
    }
}
