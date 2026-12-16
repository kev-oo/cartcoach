import Testing
@testable import Fuel

@Suite("Reading a price tag")
struct PriceTagParserTests {
    @Test func picksTheBiggestPriceOverTheUnitPrice() {
        let lines = [
            TextLine("Great Value Large White Eggs 12 ct", height: 0.03),
            TextLine("$3.24", height: 0.2),
            TextLine("27.0¢/ea", height: 0.03),
            TextLine("Unit price $0.27 per each", height: 0.03),
        ]
        #expect(PriceTagParser.parse(lines) == 3.24)
    }

    @Test func picksTheTallerOfTwoPrices() {
        let lines = [
            TextLine("Was $4.49", height: 0.04),
            TextLine("$3.99", height: 0.18),
        ]
        #expect(PriceTagParser.parse(lines) == 3.99)
    }

    @Test("Reads one price from a row", arguments: [
        ("$3.24", 3.24),
        ("3.24", 3.24),
        ("$12", 12.0),
        ("$ 5.00", 5.0),
        ("$3 24", 3.24),         // cents printed small and raised
        ("$297", 2.97),          // raised cents run together with the dollars
        ("$1299", 12.99),
        ("2 for $5", 2.5),
        ("2/$5.00", 2.5),
        ("3 for $10", 3.33),
        ("4,29", 4.29),          // decimal comma
        ("Now $2.98 each", 2.98),
        ("Unit price 18.6¢/oz $297", 2.97),  // the unit price sits beside the shelf price
        ("18.6¢/oz Unit price $2.97", 2.97),
        ("$0.27/ea $3.24", 3.24),
    ])
    func readsPrice(text: String, expected: Double) {
        #expect(PriceTagParser.prices(in: text) == [expected])
    }

    @Test("Skips numbers that aren't the shelf price", arguments: [
        "17.6¢/oz",
        "$0.18 / oz",
        "$1.25 per lb",
        "Unit price $0.27",
        "32 oz",
        "12.5",
        "1234",
        "Item 567890",
        "$0.05",                 // too small to be a price
    ])
    func skips(text: String) {
        #expect(PriceTagParser.prices(in: text).isEmpty)
    }

    @Test func pricesWithCentsBeatWholeDollars() {
        let lines = [TextLine("$29", height: 0.3), TextLine("$2.97", height: 0.1)]
        #expect(PriceTagParser.parse(lines) == 2.97)
    }

    @Test func readingsVoteForThePrice() {
        let readings = [
            [TextLine("$3.99", height: 0.1)],
            [TextLine("$3.99", height: 0.2)],
            [TextLine("$8.99", height: 0.3)],  // taller, but outvoted
            [TextLine("$39", height: 0.4)],    // no cents
            [],
        ]
        #expect(PriceTagParser.parse(readings: readings) == 3.99)
    }

    @Test func findsNothingWithoutAPrice() {
        #expect(PriceTagParser.parse([TextLine("Great Value"), TextLine("Large Eggs 12 ct")]) == nil)
    }
}
