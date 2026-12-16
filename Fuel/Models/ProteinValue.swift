import Foundation

/// The numbers behind every product card: how much protein a package holds
/// and what that protein costs.
///
/// This is plain math with no UI or storage, so it's easy to unit test
/// and reuse on later screens (Today, History, meal costs).
struct ProteinValue: Equatable, Hashable {
    /// What the whole package costs, in dollars.
    var price: Double
    /// Grams of protein in one serving, from the nutrition label.
    var proteinPerServing: Double
    /// "Servings per container" from the nutrition label.
    var servingsPerPackage: Double
    /// Calories in one serving. Optional: it doesn't affect the grade.
    var caloriesPerServing: Double?

    /// Roughly one meal's worth of protein. Used to show a relatable cost.
    static let mealProtein: Double = 30

    /// Total grams of protein in the package.
    var totalProtein: Double {
        max(0, proteinPerServing) * max(0, servingsPerPackage)
    }

    /// Grams of protein you get for one dollar. `nil` until there's a price and some protein.
    var gramsPerDollar: Double? {
        guard price > 0, totalProtein > 0 else { return nil }
        return totalProtein / price
    }

    /// What one meal's worth of protein (30 g) costs from this package.
    var costPerMeal: Double? {
        gramsPerDollar.map { Self.mealProtein / $0 }
    }

    /// What one serving costs.
    var costPerServing: Double? {
        guard price > 0, servingsPerPackage > 0 else { return nil }
        return price / servingsPerPackage
    }

    /// Share of a serving's calories that come from protein (4 calories per gram), from 0 to 1.
    var proteinCalorieShare: Double? {
        guard let calories = caloriesPerServing, calories > 0 else { return nil }
        return min(1, max(0, proteinPerServing) * 4 / calories)
    }

    /// The A–F value grade, or `nil` until the value can be worked out.
    var grade: ValueGrade? {
        gramsPerDollar.map(ValueGrade.init(gramsPerDollar:))
    }
}
