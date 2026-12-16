import Foundation
import Testing
@testable import Fuel

struct RecipeFactsTests {
    @Test func lineSaysWhosePrices() {
        #expect(RecipeFacts.line(minutes: 15, cost: 1.734, customPrices: true) == "15 min · 1 serving · $1.73 at your prices")
        #expect(RecipeFacts.line(minutes: 5, cost: 0.9, customPrices: false) == "5 min · 1 serving · $0.90 at typical NRV prices")
    }

    @Test func proteinPerDollar() {
        #expect(RecipeFacts.proteinPerDollar(protein: 61, cost: 1.73) == "35 g protein per $1")
        #expect(RecipeFacts.proteinPerDollar(protein: 20, cost: 0.004) == nil)
        #expect(RecipeFacts.proteinPerDollar(protein: 20, cost: 0) == nil)
    }

    @Test func clockText() {
        #expect(RecipeFacts.clock(180) == "3:00")
        #expect(RecipeFacts.clock(65.4) == "1:06")
        #expect(RecipeFacts.clock(0) == "0:00")
        #expect(RecipeFacts.clock(-3) == "0:00")
    }

    @Test func timerCountsDown() {
        let start = Date(timeIntervalSince1970: 1_000)
        let timer = CookingTimer(minutes: 3, startedAt: start)
        #expect(timer.remaining(at: start) == 180)
        #expect(timer.remaining(at: start.addingTimeInterval(60)) == 120)
        #expect(!timer.isFinished(at: start.addingTimeInterval(179)))
        #expect(timer.isFinished(at: start.addingTimeInterval(180)))
        #expect(timer.remaining(at: start.addingTimeInterval(500)) == 0)
    }
}
