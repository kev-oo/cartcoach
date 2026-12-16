import Foundation
import SwiftData
import Testing
@testable import Fuel

@MainActor
struct DayLogTests {
    private let container = try! ModelContainer(
        for: PantryItem.self, SavedPlan.self, PriceOverride.self, EatenMeal.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    private var context: ModelContext { container.mainContext }
    private let eggs = MealCatalog.meal("eggs-and-toast")!
    private let chili = MealCatalog.meal("turkey-chili")!

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func records() -> [EatenMeal] {
        (try? context.fetch(FetchDescriptor<EatenMeal>())) ?? []
    }

    @Test func toggleAddsThenRemoves() {
        let now = date(2026, 12, 16)
        #expect(EatenLog.toggle(eggs, slot: .breakfast, cost: 0.99, on: now, now: now, in: context))
        #expect(records().count == 1)
        #expect(EatenLog.toggle(eggs, slot: .breakfast, cost: 0.99, on: now, now: now, in: context))
        #expect(records().isEmpty)
    }

    @Test func eatenKeepsItsNumbers() throws {
        let now = date(2026, 12, 16)
        _ = EatenLog.toggle(eggs, slot: .breakfast, cost: 0.99, on: now, now: now, in: context)
        _ = EatenLog.toggle(chili, slot: .dinner, cost: 2.60, on: now, now: now, in: context)
        let breakfast = try #require(records().first { $0.slot == MealSlot.breakfast.rawValue })
        #expect(breakfast.mealID == "eggs-and-toast")
        #expect(breakfast.macros == Macros(calories: eggs.calories, protein: eggs.protein, carbs: eggs.carbs, fat: eggs.fat))
        #expect(breakfast.cost == 0.99)
        #expect(breakfast.day == Calendar.current.startOfDay(for: now))
    }

    @Test func futureDaysCantBeTicked() {
        let now = date(2026, 12, 16)
        #expect(!EatenLog.toggle(eggs, slot: .breakfast, cost: 0.99, on: date(2026, 12, 17), now: now, in: context))
        #expect(records().isEmpty)
    }

    @Test func pastDaysCanBeTicked() {
        let now = date(2026, 12, 16)
        #expect(EatenLog.toggle(eggs, slot: .breakfast, cost: 0.99, on: date(2026, 12, 15), now: now, in: context))
        #expect(records().count == 1)
    }

    @Test func leftNeverNegative() {
        #expect(DayLog.left(aim: 100, eaten: 130) == 0)
        #expect(DayLog.left(aim: 100, eaten: 40) == 60)
    }

    @Test func overAmount() {
        #expect(DayLog.over(aim: 100, eaten: 130) == 30)
        #expect(DayLog.over(aim: 100, eaten: 40) == 0)
    }

    @Test func eatenSums() {
        let a = Macros(calories: 100, protein: 10, carbs: 20, fat: 5)
        let b = Macros(calories: 50, protein: 5, carbs: 1, fat: 2)
        #expect(DayLog.eaten([a, b]) == Macros(calories: 150, protein: 15, carbs: 21, fat: 7))
        #expect(DayLog.eaten([]) == .zero)
    }

    @Test func weekStartsMonday() {
        let days = WeekStrip.days(containing: date(2026, 12, 16))
        #expect(days.count == 7)
        #expect(days.first == Calendar.current.startOfDay(for: date(2026, 12, 14)))
        #expect(days.last == Calendar.current.startOfDay(for: date(2026, 12, 20)))
    }

    @Test func sundayBelongsToItsWeek() {
        let days = WeekStrip.days(containing: date(2027, 1, 3))
        #expect(days.first == Calendar.current.startOfDay(for: date(2026, 12, 28)))
        #expect(days.last == Calendar.current.startOfDay(for: date(2027, 1, 3)))
    }
}
