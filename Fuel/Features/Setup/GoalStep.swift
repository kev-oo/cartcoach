import SwiftUI

extension SetupGoal {
    var icon: String {
        switch self {
        case .buildMuscle: "arrow.up"
        case .loseFat: "arrow.down"
        case .eatForLess: "dollarsign"
        }
    }
}

/// "What is your goal?"
struct GoalStep: View {
    @Binding var goal: SetupGoal?

    var body: some View {
        VStack(alignment: .leading, spacing: 40) {
            SetupHeading(title: "What is your goal?", detail: "We set your protein and calories from it.")
            VStack(spacing: 12) {
                ForEach(SetupGoal.allCases, id: \.self) { option in
                    OptionCard(icon: option.icon, title: option.title, detail: option.detail,
                               isSelected: goal == option) { goal = option }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: goal)
    }
}

/// "What is your weight?" on a ruler.
struct WeightStep: View {
    @Binding var weight: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 64) {
            SetupHeading(title: "What is your weight?",
                         detail: "We use it to set your protein. It stays on your phone.")
            VStack(spacing: 24) {
                SetupReadout(label: "Current weight", value: "\(Format.wholeNumber(weight)) lb")
                RulerPicker(value: $weight,
                            range: Int(SetupGoal.weightRange.lowerBound)...Int(SetupGoal.weightRange.upperBound),
                            accessibilityLabel: "Weight", accessibilityUnit: "pounds")
                    .padding(.horizontal, -20)
            }
        }
    }
}

/// The protein and calories the goal and weight work out to.
struct AimStep: View {
    let goal: SetupGoal
    let goals: PlanGoals

    var body: some View {
        VStack(alignment: .leading, spacing: 40) {
            SetupHeading(title: "Your daily aim", detail: "\(goal.title). We plan every week around this.")
            VStack(spacing: 24) {
                HStack(spacing: 0) {
                    figure(Format.wholeNumber(goals.proteinPerDay), unit: "g", label: "Protein")
                    Divider().frame(height: 64)
                    figure(Format.wholeNumber((goals.caloriesLow + goals.caloriesHigh) / 2), unit: "", label: "Calories")
                }
                Divider()
                Text("A starting point. Change it any time.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 24, style: .continuous))
        }
    }

    private func figure(_ value: String, unit: String, label: String) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 40, weight: .semibold))
                    .monospacedDigit()
                if !unit.isEmpty {
                    Text(unit).font(.title3).foregroundStyle(.secondary)
                }
            }
            Text(label)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
