import SwiftUI

/// Protein and calorie goals for the planner. The calorie range always stays at least 100 wide.
struct GoalsSheet: View {
    @Binding var protein: Double
    @Binding var caloriesLow: Double
    @Binding var caloriesHigh: Double
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Protein") {
                    Stepper(value: $protein, in: PlanGoals.proteinRange, step: 5) {
                        Text("\(Format.wholeNumber(protein)) g a day").monospacedDigit()
                    }
                }
                Section {
                    Stepper(value: $caloriesLow, in: PlanGoals.calorieRange.lowerBound...(PlanGoals.calorieRange.upperBound - PlanGoals.calorieGap), step: 100) {
                        Text("At least \(Format.wholeNumber(caloriesLow))").monospacedDigit()
                    }
                    Stepper(value: $caloriesHigh, in: (PlanGoals.calorieRange.lowerBound + PlanGoals.calorieGap)...PlanGoals.calorieRange.upperBound, step: 100) {
                        Text("At most \(Format.wholeNumber(caloriesHigh))").monospacedDigit()
                    }
                } header: {
                    Text("Calories a day")
                } footer: {
                    Text("Protein comes first. Calories are kept in this range when the budget allows.")
                }
            }
            .navigationTitle("Goals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            // Keep low at least 100 under high, whichever one moved.
            .onChange(of: caloriesLow) { _, low in
                if caloriesHigh < low + PlanGoals.calorieGap { caloriesHigh = low + PlanGoals.calorieGap }
            }
            .onChange(of: caloriesHigh) { _, high in
                if caloriesLow > high - PlanGoals.calorieGap { caloriesLow = high - PlanGoals.calorieGap }
            }
            .onDisappear(perform: applyLimits)
        }
        .presentationDetents([.medium, .large])
    }

    private func applyLimits() {
        let goals = PlanGoals(proteinPerDay: protein, caloriesLow: caloriesLow, caloriesHigh: caloriesHigh).clamped()
        protein = goals.proteinPerDay
        caloriesLow = goals.caloriesLow
        caloriesHigh = goals.caloriesHigh
    }
}
