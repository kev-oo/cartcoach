import Foundation

/// How someone feels about one food. No entry means neutral.
nonisolated enum FoodChoice: String, Codable, Sendable {
    case like, dislike
}

/// The foods someone likes and won't eat, by ingredient id. Disliked foods are never planned;
/// liked foods break ties.
nonisolated struct FoodPrefs: Codable, Equatable, Sendable {
    var choices: [String: FoodChoice] = [:]

    init() {}

    /// Reads what `stored` wrote. Blank or unreadable text gives no choices.
    init(stored: String) {
        self = (try? JSONDecoder().decode(FoodPrefs.self, from: Data(stored.utf8))) ?? FoodPrefs()
    }

    /// JSON for `@AppStorage`.
    var stored: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    var disliked: Set<String> { Set(choices.filter { $0.value == .dislike }.keys) }
    var liked: Set<String> { Set(choices.filter { $0.value == .like }.keys) }

    func allows(_ meal: Meal) -> Bool {
        !meal.parts.contains { choices[$0.ingredientID] == .dislike }
    }

    func likes(_ meal: Meal) -> Bool {
        meal.parts.contains { choices[$0.ingredientID] == .like }
    }

    /// The meals for a slot that have no disliked food.
    func meals(for slot: MealSlot) -> [Meal] {
        MealCatalog.meals(for: slot).filter(allows)
    }
}

/// Where the setup's answers are kept, next to `PlannerKeys`.
enum SetupKeys {
    static let done = "setup.done"
    static let goal = "setup.goal"
    static let weight = "setup.weight"
    static let store = "setup.store"
    static let foods = "setup.foods"
}
