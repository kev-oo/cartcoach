import Foundation

/// The swipe deck: which food is showing, the choices so far, and how to take the last one back.
nonisolated struct FoodDeckState: Equatable, Sendable {
    let foods: [String]
    private(set) var prefs: FoodPrefs
    private(set) var position = 0
    /// What each food was before it was chosen, so Undo restores it.
    private var history: [FoodChoice?] = []

    init(foods: [String], prefs: FoodPrefs = FoodPrefs()) {
        self.foods = foods
        self.prefs = prefs
    }

    var count: Int { foods.count }
    var current: String? { position < foods.count ? foods[position] : nil }
    var canUndo: Bool { !history.isEmpty && position > 0 }

    /// `nil` means neutral. Moves to the next food.
    mutating func choose(_ choice: FoodChoice?) {
        guard let food = current else { return }
        history.append(prefs.choices[food])
        prefs.choices[food] = choice
        position += 1
    }

    mutating func undo() {
        guard canUndo, let before = history.popLast() else { return }
        position -= 1
        prefs.choices[foods[position]] = before
    }

    /// Changes one food's choice without moving the deck, e.g. "Keep eggs" on the last screen.
    mutating func setChoice(_ choice: FoodChoice?, for food: String) {
        prefs.choices[food] = choice
    }

    mutating func skipRest() {
        position = foods.count
        history.removeAll()
    }
}
