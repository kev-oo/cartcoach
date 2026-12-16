import Foundation

/// What someone is working toward. Sets protein and calories from body weight, so nobody has to know
/// their macros. The numbers are starting points; the Goals sheet still takes exact ones.
nonisolated enum SetupGoal: String, CaseIterable, Codable, Sendable {
    case buildMuscle, loseFat, eatForLess

    static let weightRange: ClosedRange<Double> = 90...400
    static let defaultWeight = 170.0

    var title: String {
        switch self {
        case .buildMuscle: "Build muscle"
        case .loseFat: "Lose fat, keep muscle"
        case .eatForLess: "Eat well for less"
        }
    }

    var detail: String {
        switch self {
        case .buildMuscle: "High protein, a little extra food"
        case .loseFat: "High protein, fewer calories"
        case .eatForLess: "Balanced meals, lowest cost"
        }
    }

    /// Grams of protein and calories per pound of body weight.
    private var perPound: (protein: Double, calories: Double) {
        switch self {
        case .buildMuscle: (0.9, 16)
        case .loseFat: (1.0, 12)
        case .eatForLess: (0.7, 14)
        }
    }

    /// Protein to the nearest 10 g, calories to the nearest 100, a range of 200 either side, kept inside
    /// the Goals sheet's limits.
    func goals(weight: Double) -> PlanGoals {
        let protein = (weight * perPound.protein / 10).rounded() * 10
        let calories = (weight * perPound.calories / 100).rounded() * 100
        return PlanGoals(proteinPerDay: protein, caloriesLow: calories - 200, caloriesHigh: calories + 200).clamped()
    }
}
