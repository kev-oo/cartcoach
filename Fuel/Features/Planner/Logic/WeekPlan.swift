import Foundation

/// Seven days of four meals, stored as meal ids so it can be saved.
nonisolated struct WeekPlan: Codable, Equatable, Sendable {
    /// `days[day][slot]`, slots in `MealSlot.allCases` order.
    var days: [[String]]

    static let dayCount = 7

    func meal(day: Int, slot: MealSlot) -> Meal? {
        guard days.indices.contains(day), let index = MealSlot.allCases.firstIndex(of: slot),
              days[day].indices.contains(index) else { return nil }
        return MealCatalog.meal(days[day][index])
    }

    mutating func set(_ mealID: String, day: Int, slot: MealSlot) {
        guard days.indices.contains(day), let index = MealSlot.allCases.firstIndex(of: slot),
              days[day].indices.contains(index) else { return }
        days[day][index] = mealID
    }

    /// How many times each meal appears this week.
    var mealCounts: [String: Int] {
        days.flatMap { $0 }.reduce(into: [:]) { $0[$1, default: 0] += 1 }
    }

    /// Seven full days, and every meal still exists. Plans saved before a meal was retired aren't.
    var isKnown: Bool {
        days.count == Self.dayCount
            && days.allSatisfy { $0.count == MealSlot.allCases.count }
            && days.joined().allSatisfy { MealCatalog.meal($0) != nil }
    }
}
