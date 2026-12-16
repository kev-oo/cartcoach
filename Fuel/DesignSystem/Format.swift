import Foundation

/// How numbers read everywhere in the app, so every screen shows them the same way.
nonisolated enum Format {
    /// "$4.29"
    static func money(_ amount: Double) -> String {
        amount.formatted(.currency(code: "USD"))
    }

    /// "18 g", "2.5 g"
    static func grams(_ grams: Double) -> String {
        "\(number(grams)) g"
    }

    /// "24"
    static func wholeNumber(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }

    /// "18", "2.5": up to one decimal, no trailing zeros.
    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    /// "42%"
    static func percent(_ share: Double) -> String {
        share.formatted(.percent.precision(.fractionLength(0)))
    }
}
