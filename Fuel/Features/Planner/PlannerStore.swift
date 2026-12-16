import Foundation
import SwiftData

/// The current week's plan. Only one is kept: `save` replaces any older plan.
@Model
final class SavedPlan {
    var planData: Data
    var budget: Double
    var seed: Int64
    var createdAt: Date
    /// Ingredient ids ticked off on the shopping list.
    var checked: [String]
    /// From the planner: the budget that reaches the protein goal, when this one doesn't.
    var budgetForGoal: Double?
    var goalReachable: Bool = true
    /// What the list cost when the plan was made. Above the budget means no week fit it.
    var plannedTotal: Double = 0

    init(plan: WeekPlan, budget: Double, seed: UInt64, createdAt: Date = .now) {
        planData = (try? JSONEncoder().encode(plan)) ?? Data()
        self.budget = budget
        self.seed = Int64(bitPattern: seed)
        self.createdAt = createdAt
        checked = []
    }

    /// The plan, or `nil` when it can't be read or names a meal the app no longer has.
    var plan: WeekPlan? {
        guard let plan = try? JSONDecoder().decode(WeekPlan.self, from: planData), plan.isKnown else { return nil }
        return plan
    }

    /// Swaps in an edited plan. Checkmarks stay on ingredients that are still on the list.
    func replacePlan(_ plan: WeekPlan) {
        planData = (try? JSONEncoder().encode(plan)) ?? planData
        let stillListed = Set(ShoppingList.amounts(for: plan).keys)
        checked = checked.filter(stillListed.contains)
    }

    /// Saves a new plan and deletes every older one.
    @discardableResult
    static func save(_ plan: WeekPlan, budget: Double, seed: UInt64, in context: ModelContext) -> SavedPlan {
        try? context.delete(model: SavedPlan.self)
        let saved = SavedPlan(plan: plan, budget: budget, seed: seed)
        context.insert(saved)
        try? context.save()
        return saved
    }

    /// Saves a planner result, with its note about the protein goal.
    @discardableResult
    static func save(_ result: PlanResult, budget: Double, seed: UInt64, in context: ModelContext) -> SavedPlan {
        let saved = save(result.plan, budget: budget, seed: seed, in: context)
        saved.budgetForGoal = result.budgetForGoal
        saved.goalReachable = result.goalReachable
        saved.plannedTotal = result.totals.listTotal
        try? context.save()
        return saved
    }
}

/// A package price the user set for one ingredient.
@Model
final class PriceOverride {
    @Attribute(.unique) var ingredientID: String
    var price: Double

    init(ingredientID: String, price: Double) {
        self.ingredientID = ingredientID
        self.price = price
    }

    /// Sets the user's price for an ingredient, or goes back to the typical price with `nil`.
    /// Prices that aren't valid (zero, negative, $1,000 or more) are ignored.
    static func set(_ price: Double?, for ingredientID: String, in context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<PriceOverride>(predicate: #Predicate { $0.ingredientID == ingredientID }))) ?? []
        guard let price else {
            existing.forEach(context.delete)
            try? context.save()
            return
        }
        guard PriceBook.isValidOverride(price) else { return }
        if let override = existing.first {
            override.price = price
        } else {
            context.insert(PriceOverride(ingredientID: ingredientID, price: price))
        }
        try? context.save()
    }
}

extension PriceBook {
    init(_ overrides: [PriceOverride]) {
        self.init(overrides: Dictionary(overrides.map { ($0.ingredientID, $0.price) }, uniquingKeysWith: { _, last in last }))
    }
}

/// Where the planner's budget and goals are kept in `@AppStorage`.
enum PlannerKeys {
    static let budget = "planner.budget"
    static let protein = "planner.protein"
    static let caloriesLow = "planner.caloriesLow"
    static let caloriesHigh = "planner.caloriesHigh"
}
