import SwiftUI

/// Drag a weekly budget, check the goals, tap Make my plan.
struct PlanSetupView: View {
    @Binding var budget: Double
    let goals: PlanGoals
    let isPlanning: Bool
    let onEditGoals: () -> Void
    let onMake: () -> Void

    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Plan my week")
                        .font(.largeTitle.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick a budget. We pick simple meals that fit it and hit your protein.")
                        .foregroundStyle(.secondary)
                }
                .entrance(appeared, order: 0)

                BudgetCard(budget: $budget)
                    .entrance(appeared, order: 1)

                goalsRow
                    .entrance(appeared, order: 2)

                Button(action: onMake) {
                    ZStack {
                        Text("Make my plan").opacity(isPlanning ? 0 : 1)
                        if isPlanning { ProgressView().tint(Color(.systemBackground)) }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isPlanning)
                .accessibilityLabel(isPlanning ? "Making your plan" : "Make my plan")
                .entrance(appeared, order: 3)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { appeared = true }
    }

    private var goalsRow: some View {
        Button(action: onEditGoals) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Goals")
                        .font(.body.weight(.medium))
                    Text("\(Format.wholeNumber(goals.proteinPerDay)) g protein · \(Format.wholeNumber(goals.caloriesLow))–\(Format.wholeNumber(goals.caloriesHigh)) cal a day")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// The weekly budget: a big amount and a slider from $20 to $100 in whole dollars.
struct BudgetCard: View {
    @Binding var budget: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Weekly budget")
                .font(.body.weight(.medium))
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(PlanText.dollars(budget))
                    .font(.system(size: 56, weight: .medium))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: budget))
                    .animation(Motion.feedback, value: budget)
                Text("a week")
                    .foregroundStyle(.secondary)
            }
            // Rounded to whole dollars here rather than with `step`, which draws 80 tick marks.
            Slider(value: Binding(get: { budget }, set: { budget = $0.rounded() }), in: 20...100) {
                Text("Weekly budget")
            } minimumValueLabel: {
                Text("$20").font(.caption).foregroundStyle(.secondary)
            } maximumValueLabel: {
                Text("$100").font(.caption).foregroundStyle(.secondary)
            }
            .accessibilityValue(PlanText.dollars(budget))
        }
        .padding(20)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20, style: .continuous))
    }
}
