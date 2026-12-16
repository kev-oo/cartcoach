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

    /// Saves a new plan and deletes every older one.
    @discardableResult
    static func save(_ plan: WeekPlan, budget: Double, seed: UInt64, in context: ModelContext) -> SavedPlan {
        try? context.delete(model: SavedPlan.self)
        let saved = SavedPlan(plan: plan, budget: budget, seed: seed)
        context.insert(saved)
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
