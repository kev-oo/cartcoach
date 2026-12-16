import Foundation

/// A note about a meal time that dislikes have thinned out.
nonisolated enum SlotNote: Equatable, Sendable {
    /// No meals left; the week can't be built until a food comes back.
    case empty(String)
    /// One or two meals left; the week repeats.
    case thin(String)
}

/// The setup's lines.
nonisolated enum SetupText {
    /// "We'll aim for 150 g protein and 2,700 calories a day."
    static func aim(_ goals: PlanGoals) -> String {
        "We'll aim for \(Format.wholeNumber(goals.proteinPerDay)) g protein and \(Format.wholeNumber(middle(goals))) calories a day."
    }

    /// "150 g protein · 2,700 cal · $55 a week · Walmart · 3 foods you skip"
    static func summary(goals: PlanGoals, budget: Double, store: String?, skipped: Int) -> String {
        var parts = ["\(Format.wholeNumber(goals.proteinPerDay)) g protein",
                     "\(Format.wholeNumber(middle(goals))) cal",
                     "\(PlanText.dollars(budget)) a week"]
        if let store { parts.append(store) }
        if skipped > 0 { parts.append(skipped == 1 ? "1 food you skip" : "\(skipped) foods you skip") }
        return parts.joined(separator: " · ")
    }

    /// Whether dislikes leave this meal time with no meals, or only one or two.
    static func slotNote(_ slot: MealSlot, foods: FoodPrefs) -> SlotNote? {
        let left = foods.meals(for: slot).count
        let name = slot.title.lowercased()
        if left == 0 {
            return .empty("Every \(name) has \(list(blockers(slot, foods: foods).map(shortName))). Keep one?")
        }
        return left <= 2 ? .thin("You'll see the same \(name) most days.") : nil
    }

    /// The disliked foods used by a slot's meals, in catalog order.
    static func blockers(_ slot: MealSlot, foods: FoodPrefs) -> [Ingredient] {
        let used = Set(MealCatalog.meals(for: slot).flatMap { $0.parts.map(\.ingredientID) })
        return MealCatalog.ingredients.filter { used.contains($0.id) && foods.choices[$0.id] == .dislike }
    }

    /// New people see setup; anyone who already made a plan skips it.
    static func needsSetup(done: Bool, hasSavedPlan: Bool) -> Bool {
        !done && !hasSavedPlan
    }

    /// "eggs", "chicken thighs", "Greek yogurt".
    static func shortName(_ ingredient: Ingredient) -> String {
        ingredient.partName.isEmpty ? ingredient.name.lowercased() : ingredient.partName
    }

    private static func middle(_ goals: PlanGoals) -> Double {
        (goals.caloriesLow + goals.caloriesHigh) / 2
    }

    /// "a", "a or b", "a, b or c".
    private static func list(_ names: [String]) -> String {
        guard names.count > 1 else { return names.first ?? "" }
        return names.dropLast().joined(separator: ", ") + " or " + names.last!
    }
}
