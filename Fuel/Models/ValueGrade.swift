import Foundation

/// A–F grade for how much protein a dollar buys.
///
/// Rough guide at typical US grocery prices: dry beans, lentils and canned tuna
/// usually grade A; eggs, chicken and whey powder A or B; Greek yogurt C;
/// most protein bars and ready-to-drink shakes D. Tune the cutoffs as real
/// scans come in.
enum ValueGrade: String, CaseIterable, Comparable {
    case a = "A"
    case b = "B"
    case c = "C"
    case d = "D"
    case f = "F"

    init(gramsPerDollar: Double) {
        self = Self.allCases.first { gramsPerDollar >= $0.minimumGramsPerDollar } ?? .f
    }

    /// The lowest grams-per-dollar that earns this grade.
    var minimumGramsPerDollar: Double {
        switch self {
        case .a: 25
        case .b: 18
        case .c: 12
        case .d: 6
        case .f: 0
        }
    }

    /// Short verdict shown next to the grade.
    var verdict: String {
        switch self {
        case .a: "Great protein value"
        case .b: "Good protein value"
        case .c: "Okay protein value"
        case .d: "Pricey protein"
        case .f: "Not a protein buy"
        }
    }

    /// A is best, so A sorts first.
    static func < (lhs: ValueGrade, rhs: ValueGrade) -> Bool {
        lhs.minimumGramsPerDollar > rhs.minimumGramsPerDollar
    }
}
