import Testing
@testable import Fuel

@Suite("Protein value math")
struct ProteinValueTests {
    /// Jif peanut butter: 7 g × 14 servings = 98 g of protein for $4.00.
    let peanutButter = ProteinValue(price: 4, proteinPerServing: 7, servingsPerPackage: 14, caloriesPerServing: 190)

    @Test func totalsAndCosts() throws {
        #expect(peanutButter.totalProtein == 98)
        #expect(peanutButter.gramsPerDollar == 24.5)
        let meal = try #require(peanutButter.costPerMeal)
        #expect(abs(meal - 30 / 24.5) < 0.0001)
        let serving = try #require(peanutButter.costPerServing)
        #expect(abs(serving - 4.0 / 14) < 0.0001)
        #expect(peanutButter.grade == .b)
    }

    @Test func noValueWithoutPriceOrProtein() {
        #expect(ProteinValue(price: 0, proteinPerServing: 7, servingsPerPackage: 14).gramsPerDollar == nil)
        #expect(ProteinValue(price: 4, proteinPerServing: 0, servingsPerPackage: 14).gramsPerDollar == nil)
        #expect(ProteinValue(price: 4, proteinPerServing: 7, servingsPerPackage: 0).grade == nil)
    }

    @Test func negativeNumbersCountAsZero() {
        #expect(ProteinValue(price: 4, proteinPerServing: -7, servingsPerPackage: 14).totalProtein == 0)
    }

    @Test func proteinCalorieShare() throws {
        let yogurt = ProteinValue(price: 1.48, proteinPerServing: 18, servingsPerPackage: 1, caloriesPerServing: 90)
        #expect(try #require(yogurt.proteinCalorieShare) == 0.8)
        #expect(ProteinValue(price: 1, proteinPerServing: 5, servingsPerPackage: 1).proteinCalorieShare == nil)
        // Bad label data can't push the share past 100%.
        #expect(ProteinValue(price: 1, proteinPerServing: 50, servingsPerPackage: 1, caloriesPerServing: 100).proteinCalorieShare == 1)
    }

    @Test("Grade cutoffs", arguments: [
        (40.0, ValueGrade.a), (25, .a), (24.9, .b), (18, .b), (17.9, .c),
        (12, .c), (11.9, .d), (6, .d), (5.9, .f), (0, .f),
    ])
    func gradeCutoffs(gramsPerDollar: Double, expected: ValueGrade) {
        #expect(ValueGrade(gramsPerDollar: gramsPerDollar) == expected)
    }

    @Test func bestGradeSortsFirst() {
        #expect([ValueGrade.c, .a, .f, .b].sorted() == [.a, .b, .c, .f])
    }
}
