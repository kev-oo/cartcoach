import Foundation

/// Sums and what's left for a day of eating.
nonisolated enum DayLog {
    static func eaten(_ records: [Macros]) -> Macros {
        records.reduce(.zero) { total, item in
            Macros(calories: total.calories + item.calories, protein: total.protein + item.protein,
                   carbs: total.carbs + item.carbs, fat: total.fat + item.fat)
        }
    }

    /// What's left of the aim, never below zero.
    static func left(aim: Double, eaten: Double) -> Double { max(aim - eaten, 0) }

    /// How far past the aim, or zero.
    static func over(aim: Double, eaten: Double) -> Double { max(eaten - aim, 0) }
}

/// The plan's week around a date: Monday to Sunday, as start-of-day dates.
nonisolated enum WeekStrip {
    static func days(containing date: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: date)
        let monday = calendar.date(byAdding: .day, value: -PlanText.dayIndex(of: today, calendar: calendar), to: today) ?? today
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: monday) }
    }
}
