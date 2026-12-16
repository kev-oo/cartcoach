import SwiftData
import SwiftUI

/// The planned week: totals, a note if something's off, the day's four meals, and the way to the list.
struct PlanWeekView: View {
    let saved: SavedPlan
    let plan: WeekPlan
    let prices: PriceBook
    let goals: PlanGoals
    let onNewPlan: () -> Void

    @State private var day = PlanText.dayIndex(of: .now)
    @State private var swapping: SwapTarget?
    @State private var appeared = false

    private var totals: PlanTotals { ShoppingList.totals(for: plan, prices: prices) }
    private var overBy: Double { totals.listTotal - saved.budget }

    var body: some View {
        let totals = totals
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header(totals)
                    .entrance(appeared, order: 0)
                if let overNote = PlanText.overBudgetNote(budget: saved.budget, total: totals.listTotal, plannedTotal: saved.plannedTotal) {
                    noteCard(overNote, action: ("Make a new plan", onNewPlan))
                        .entrance(appeared, order: 1)
                } else if let note = goalNote(totals) {
                    noteCard(note)
                        .entrance(appeared, order: 1)
                }
                dayPicker
                    .entrance(appeared, order: 1)
                meals
                    .entrance(appeared, order: 2)
                VStack(spacing: 12) {
                    NavigationLink {
                        ShoppingListScreen(saved: saved, plan: plan, prices: prices)
                    } label: {
                        Text("Shopping list").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button("Make a new plan", action: onNewPlan)
                        .buttonStyle(QuietButtonStyle())
                }
                .entrance(appeared, order: 3)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $swapping) { target in
            SwapSheet(saved: saved, plan: plan, target: target, prices: prices, goals: goals)
        }
        .onAppear { appeared = true }
    }

    // MARK: Header

    private func header(_ totals: PlanTotals) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your week")
                    .font(.system(size: 34, weight: .medium))
                Spacer()
                NavigationLink("Prices") { PricesScreen() }
                    .buttonStyle(QuietButtonStyle())
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Format.money(totals.listTotal))
                    .font(.title2.weight(.medium))
                    .foregroundStyle(overBy > 0.005 ? Color.red : Color.primary)
                Text("of \(PlanText.dollars(saved.budget))")
                    .foregroundStyle(.secondary)
            }
            .monospacedDigit()
            Text("\(Format.wholeNumber(totals.proteinPerDay)) g protein a day · \(Format.wholeNumber(totals.caloriesPerDay)) cal a day")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private func goalNote(_ totals: PlanTotals) -> String? {
        PlanText.goalNote(budget: saved.budget, proteinPerDay: totals.proteinPerDay,
                                 budgetForGoal: saved.budgetForGoal, goalReachable: saved.goalReachable,
                                 goal: goals.proteinPerDay)
    }

    private func noteCard(_ text: String, action: (title: String, run: () -> Void)? = nil) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 12) {
                Text(text)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                if let action {
                    Button(action.title, action: action.run)
                        .font(.subheadline.weight(.medium))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16, style: .continuous))
    }

    // MARK: Days and meals

    private var dayPicker: some View {
        let today = PlanText.dayIndex(of: .now)
        return HStack(spacing: 6) {
            ForEach(0..<WeekPlan.dayCount, id: \.self) { index in
                Button {
                    withAnimation(Motion.feedback) { day = index }
                } label: {
                    VStack(spacing: 4) {
                        Text(PlanText.dayNames[index])
                            .font(.subheadline.weight(.medium))
                        Circle()
                            .frame(width: 4, height: 4)
                            .opacity(index == today ? 1 : 0)
                    }
                    .foregroundStyle(index == day ? Color(.systemBackground) : Color.primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(index == day ? Color.accentColor : Color(.secondarySystemBackground),
                                in: .rect(cornerRadius: 12, style: .continuous))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(PlanText.dayNames[index] + (index == today ? ", today" : ""))
                .accessibilityAddTraits(index == day ? .isSelected : [])
            }
        }
    }

    private var meals: some View {
        VStack(spacing: 0) {
            ForEach(Array(MealSlot.allCases.enumerated()), id: \.element) { position, slot in
                if position > 0 { Divider().padding(.leading, 16) }
                if let meal = plan.meal(day: day, slot: slot) {
                    Button {
                        swapping = SwapTarget(day: day, slot: slot)
                    } label: {
                        MealRow(slot: slot, meal: meal, cost: meal.cost(with: prices))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Swap this meal")
                }
            }
        }
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20, style: .continuous))
    }
}

/// Which meal is being swapped.
struct SwapTarget: Identifiable, Hashable {
    let day: Int
    let slot: MealSlot
    var id: String { "\(day)-\(slot.rawValue)" }
}

/// One meal: the slot, what it is, what goes in it, and its cost and protein.
struct MealRow: View {
    let slot: MealSlot
    let meal: Meal
    let cost: Double

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(meal.name)
                    .font(.body.weight(.medium))
                Text(meal.partsText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(Format.money(cost)) · \(Format.wholeNumber(meal.protein)) g")
                    .font(.subheadline.monospacedDigit())
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.tertiary)
                .padding(.top, 2)
                .accessibilityHidden(true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}
