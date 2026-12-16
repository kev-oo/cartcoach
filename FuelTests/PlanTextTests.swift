import Foundation
import Testing
@testable import Fuel

struct PlanTextTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    private func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12))!
    }

    @Test func dayIndexStartsOnMonday() {
        #expect(PlanText.dayIndex(of: date(14), calendar: calendar) == 0) // Monday
        #expect(PlanText.dayIndex(of: date(16), calendar: calendar) == 2) // Wednesday
        #expect(PlanText.dayIndex(of: date(20), calendar: calendar) == 6) // Sunday
        #expect(PlanText.dayNames == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
    }

    @Test func dollarsHaveNoCents() {
        #expect(PlanText.dollars(40) == "$40")
        #expect(PlanText.dollars(34) == "$34")
    }

    @Test func goalNoteNamesTheBudgetThatReachesIt() {
        let note = PlanText.goalNote(budget: 25, proteinPerDay: 110.4, budgetForGoal: 34, goalReachable: true, goal: 150)
        #expect(note == "$25 gets you about 110 g a day. $34 reaches 150 g.")
    }

    @Test func goalNoteWhenNoBudgetReachesIt() {
        let note = PlanText.goalNote(budget: 30, proteinPerDay: 160, budgetForGoal: 80, goalReachable: false, goal: 250)
        #expect(note == "$30 gets you about 160 g a day. 250 g is more than these meals can reach.")
    }

    @Test func noGoalNoteWhenGoalIsMet() {
        #expect(PlanText.goalNote(budget: 60, proteinPerDay: 152, budgetForGoal: nil, goalReachable: true, goal: 150) == nil)
    }

    @Test func swapChangeShowsSignedDeltas() {
        #expect(PlanText.swapChange(cost: 0.4, proteinPerDay: -6) == "+$0.40 · −6 g a day")
        #expect(PlanText.swapChange(cost: -1.25, proteinPerDay: 3.4) == "−$1.25 · +3 g a day")
        #expect(PlanText.swapChange(cost: 0.001, proteinPerDay: 0.2) == "Same cost · same protein")
    }

    @Test func overBudgetNoteExplainsWhy() {
        // Planned over budget: no week of these meals fits.
        #expect(PlanText.overBudgetNote(budget: 20, total: 51.86, plannedTotal: 51.86)
                == "No week of these meals fits $20. The cheapest is $51.86.")
        // Planned under budget, then prices went up.
        #expect(PlanText.overBudgetNote(budget: 55, total: 57.86, plannedTotal: 53.96)
                == "Over budget by $2.86")
        #expect(PlanText.overBudgetNote(budget: 55, total: 53.96, plannedTotal: 53.96) == nil)
    }
}
