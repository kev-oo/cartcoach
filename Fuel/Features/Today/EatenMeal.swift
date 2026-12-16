import Foundation
import SwiftData

/// A planned meal someone ate. Keeps its own numbers, so swapping the plan later doesn't change the past.
@Model
final class EatenMeal {
    /// Start of the day it was eaten.
    var day: Date
    /// `MealSlot.rawValue`.
    var slot: String
    var mealID: String
    var eatenAt: Date
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var cost: Double

    init(meal: Meal, slot: MealSlot, cost: Double, day: Date, at: Date, calendar: Calendar = .current) {
        self.day = calendar.startOfDay(for: day)
        self.slot = slot.rawValue
        mealID = meal.id
        eatenAt = at
        calories = meal.calories
        protein = meal.protein
        carbs = meal.carbs
        fat = meal.fat
        self.cost = cost
    }

    var macros: Macros { Macros(calories: calories, protein: protein, carbs: carbs, fat: fat) }
}

@MainActor
enum EatenLog {
    /// Marks a planned meal eaten, or unmarks it if it already was. Days after today can't be ticked.
    /// Returns whether anything changed.
    @discardableResult
    static func toggle(_ meal: Meal, slot: MealSlot, cost: Double, on day: Date, now: Date = .now,
                       in context: ModelContext, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: day)
        guard start <= calendar.startOfDay(for: now) else { return false }
        let slotName = slot.rawValue
        let existing = (try? context.fetch(FetchDescriptor<EatenMeal>(
            predicate: #Predicate { $0.day == start && $0.slot == slotName }))) ?? []
        if existing.isEmpty {
            context.insert(EatenMeal(meal: meal, slot: slot, cost: cost, day: start, at: now, calendar: calendar))
        } else {
            existing.forEach(context.delete)
        }
        try? context.save()
        return true
    }
}
