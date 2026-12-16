import Foundation

/// Words and numbers the planner screens show, kept here so they can be tested.
nonisolated enum PlanText {
    static let dayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    /// The plan's day for a date: Monday is 0, Sunday is 6.
    static func dayIndex(of date: Date, calendar: Calendar = .current) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7
    }

    /// "$40": a budget in whole dollars.
    static func dollars(_ amount: Double) -> String {
        amount.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    /// The note when the plan misses the protein goal, or `nil` when it meets it.
    static func goalNote(budget: Double, proteinPerDay: Double, budgetForGoal: Double?,
                         goalReachable: Bool, goal: Double) -> String? {
        guard let budgetForGoal else { return nil }
        let reached = "\(dollars(budget)) gets you about \(Format.wholeNumber(proteinPerDay)) g a day."
        guard goalReachable else {
            return "\(reached) \(Format.wholeNumber(goal)) g is more than these meals can reach."
        }
        return "\(reached) \(dollars(budgetForGoal)) reaches \(Format.wholeNumber(goal)) g."
    }

    /// The note when the list costs more than the budget, or `nil` when it fits.
    /// A plan that was already over budget when it was made is the cheapest week there is.
    static func overBudgetNote(budget: Double, total: Double, plannedTotal: Double) -> String? {
        guard total > budget + 0.005 else { return nil }
        if plannedTotal > budget + 0.005 {
            return "No week of these meals fits \(dollars(budget)). The cheapest is \(Format.money(plannedTotal))."
        }
        return "Over budget by \(Format.money(total - budget))"
    }

    /// "+$0.40 · −6 g a day": what swapping a meal does to the list total and daily protein.
    static func swapChange(cost: Double, proteinPerDay: Double) -> String {
        let roundedProtein = proteinPerDay.rounded()
        if abs(cost) < 0.005 && roundedProtein == 0 { return "Same cost · same protein" }
        let costText = abs(cost) < 0.005 ? "Same cost" : signed(Format.money(abs(cost)), cost)
        let proteinText = roundedProtein == 0 ? "same protein" : signed("\(Format.wholeNumber(abs(roundedProtein))) g a day", roundedProtein)
        return "\(costText) · \(proteinText)"
    }

    private static func signed(_ text: String, _ value: Double) -> String {
        (value < 0 ? "\u{2212}" : "+") + text
    }
}
