import SwiftUI

/// "What's your weekly grocery budget?" on a ruler.
struct BudgetStep: View {
    @Binding var budget: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 64) {
            SetupHeading(title: "What's your weekly grocery budget?",
                         detail: "We keep your shopping list under it.")
            VStack(spacing: 24) {
                SetupReadout(label: "Each week", value: PlanText.dollars(budget))
                RulerPicker(value: $budget, range: 20...100,
                            accessibilityLabel: "Weekly budget", accessibilityUnit: "dollars")
                    .padding(.horizontal, -20)
            }
        }
    }
}

/// "Where do you shop most?"
struct StoreStep: View {
    @Binding var store: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 40) {
            SetupHeading(title: "Where do you shop most?", detail: "Your shopping list starts there.")
            VStack(spacing: 12) {
                ForEach(Stores.defaults, id: \.self) { name in
                    OptionCard(icon: "cart", title: name, isSelected: store == name) { store = name }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: store)
    }
}
