import SwiftData
import SwiftUI

/// Up to three other meals for one slot that keep the week in budget.
struct SwapSheet: View {
    let saved: SavedPlan
    let plan: WeekPlan
    let target: SwapTarget
    let prices: PriceBook
    let goals: PlanGoals

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SetupKeys.foods) private var foods = ""

    private struct Option: Identifiable {
        let meal: Meal
        let plan: WeekPlan
        let change: String
        var id: String { meal.id }
    }

    private var options: [Option] {
        let before = ShoppingList.totals(for: plan, prices: prices)
        let current = plan.meal(day: target.day, slot: target.slot)
        return MealPlanner()
            .alternatives(day: target.day, slot: target.slot, in: plan, budget: max(saved.budget, before.listTotal),
                          goals: goals, prices: prices, foods: FoodPrefs(stored: foods))
            .map { meal in
                var swapped = plan
                swapped.set(meal.id, day: target.day, slot: target.slot)
                let after = ShoppingList.totals(for: swapped, prices: prices)
                let proteinChange = (meal.protein - (current?.protein ?? 0)) / Double(WeekPlan.dayCount)
                return Option(meal: meal, plan: swapped,
                              change: PlanText.swapChange(cost: after.listTotal - before.listTotal, proteinPerDay: proteinChange))
            }
    }

    var body: some View {
        NavigationStack {
            let options = options
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let current = plan.meal(day: target.day, slot: target.slot) {
                        Text("Now: \(current.name)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if options.isEmpty {
                        Text("No other meals fit this budget")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 120)
                    }
                    ForEach(options) { option in
                        Button {
                            saved.replacePlan(option.plan)
                            try? context.save()
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                MealThumbnail(meal: option.meal, size: 72)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(option.meal.name)
                                        .font(.body.weight(.medium))
                                    CalorieLabel(calories: option.meal.calories)
                                    MacroLine(meal: option.meal)
                                    Text(option.change)
                                        .font(.footnote.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .statCard(cornerRadius: 16)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Swap \(target.slot.title.lowercased()), \(PlanText.dayNames[target.day])")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
