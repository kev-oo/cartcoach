import Testing
@testable import Fuel

struct FoodDeckStateTests {
    @Test func walksTheDeck() {
        var deck = FoodDeckState(foods: ["eggs", "milk", "oats"])
        #expect(deck.current == "eggs" && deck.position == 0 && deck.count == 3)
        deck.choose(.like)
        deck.choose(.dislike)
        #expect(deck.current == "oats")
        deck.choose(nil)
        #expect(deck.current == nil)
        #expect(deck.prefs.choices == ["eggs": .like, "milk": .dislike])
    }

    @Test func undoGoesBackOne() {
        var deck = FoodDeckState(foods: ["eggs", "milk", "oats"])
        deck.choose(.like)
        deck.choose(.dislike)
        deck.undo()
        #expect(deck.current == "milk" && deck.position == 1)
        #expect(deck.prefs.choices == ["eggs": .like])
    }

    @Test func undoAtStartDoesNothing() {
        var deck = FoodDeckState(foods: ["eggs", "milk"], prefs: FoodPrefs())
        deck.undo()
        #expect(deck.current == "eggs" && deck.position == 0)
    }

    @Test func undoKeepsAnEarlierChoice() {
        var start = FoodPrefs()
        start.choices["milk"] = .like
        var deck = FoodDeckState(foods: ["eggs", "milk"], prefs: start)
        deck.choose(nil)
        deck.choose(.dislike)
        #expect(deck.prefs.choices["milk"] == .dislike)
        deck.undo()
        #expect(deck.prefs.choices["milk"] == .like)
    }

    @Test func skipRestKeepsChoices() {
        var deck = FoodDeckState(foods: ["eggs", "milk", "oats"])
        deck.choose(.dislike)
        deck.skipRest()
        #expect(deck.current == nil)
        #expect(deck.prefs.choices == ["eggs": .dislike])
        deck.choose(.like)
        #expect(deck.prefs.choices == ["eggs": .dislike])
    }

    @Test func setChoiceChangesOnlyThatFood() {
        var deck = FoodDeckState(foods: ["eggs", "milk", "oats"])
        deck.choose(.dislike)
        deck.choose(.dislike)
        deck.setChoice(nil, for: "eggs")
        #expect(deck.prefs.choices == ["milk": .dislike])
        #expect(deck.current == "oats")
    }
}
