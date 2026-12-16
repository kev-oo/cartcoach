import SwiftUI

/// One of the day's meals: photo, slot and price, name, calories and macros, and the Ate it button.
struct TodayMealRow<Destination: View>: View {
    let slot: MealSlot
    let meal: Meal
    let cost: Double
    let eatenAt: Date?
    let canTick: Bool
    let onTick: () -> Void
    @ViewBuilder let destination: () -> Destination

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            NavigationLink(destination: destination) {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    MealThumbnail(meal: meal, size: 80)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(slot.title) · \(Format.money(cost))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(meal.name)
                            .font(.body.weight(.semibold))
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        CalorieLabel(calories: meal.calories)
                        MacroLine(meal: meal)
                        if let eatenAt {
                            Text("Eaten \(eatenAt.formatted(date: .omitted, time: .shortened))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the recipe")

            if canTick {
                Button(action: onTick) {
                    Image(systemName: eatenAt == nil ? "plus" : "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(eatenAt == nil ? Color.primary : Color(.systemBackground))
                        .frame(width: 44, height: 44)
                        .background {
                            if eatenAt == nil {
                                Circle().fill(Color(.systemBackground))
                                    .overlay(Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
                                    .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
                            } else {
                                Circle().fill(Color.primary)
                            }
                        }
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(eatenAt == nil ? "Ate it" : "Eaten")
                .accessibilityHint(eatenAt == nil ? "Marks \(meal.name) as eaten" : "Unmarks \(meal.name)")
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .statCard()
    }
}
