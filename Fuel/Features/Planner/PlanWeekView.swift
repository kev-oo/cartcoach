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
    @State private var appeared = false
    @Environment(\.dynamicTypeSize) private var typeSize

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
                dayRings
                    .entrance(appeared, order: 2)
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

    /// The picked day's planned calories, protein, carbs and fat against the daily aims.
    private var dayRings: some View {
        let planned = Macros.day(day, in: plan)
        let aims = MacroAims(goals: goals)
        let small: [Macro] = [.protein, .carbs, .fat]
        let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: typeSize.isAccessibilitySize ? 1 : 3)
        return VStack(spacing: 12) {
            RingCard(macro: .calories, value: planned.calories, aim: aims.calories, wide: true)
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(small, id: \.self) { macro in
                    RingCard(macro: macro, value: macro.value(in: planned), aim: macro.value(in: aims), wide: false)
                }
            }
        }
        .animation(Motion.enter, value: day)
    }

    private var meals: some View {
        VStack(spacing: 12) {
            ForEach(MealSlot.allCases, id: \.self) { slot in
                if let meal = plan.meal(day: day, slot: slot) {
                    NavigationLink {
                        RecipeScreen(saved: saved, target: SwapTarget(day: day, slot: slot), prices: prices, goals: goals)
                    } label: {
                        MealRow(slot: slot, meal: meal, cost: meal.cost(with: prices))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens the recipe")
                }
            }
        }
    }
}

/// One meal slot of the week: which day, which meal.
struct SwapTarget: Identifiable, Hashable {
    let day: Int
    let slot: MealSlot
    var id: String { "\(day)-\(slot.rawValue)" }
}

/// One meal as a card: its photo, the slot and price, the name, calories and macros.
struct MealRow: View {
    let slot: MealSlot
    let meal: Meal
    let cost: Double
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        layout {
            MealThumbnail(meal: meal, size: 88)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(slot.title) · \(Format.money(cost))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text(meal.name)
                    .font(.body.weight(.medium))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                CalorieLabel(calories: meal.calories)
                    .padding(.top, 2)
                MacroLine(meal: meal)
            }
            if !typeSize.isAccessibilitySize {
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .statCard()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// A meal's photo, cropped square with rounded corners. A fork and knife when there's no photo.
struct MealThumbnail: View {
    let meal: Meal
    let size: CGFloat

    var body: some View {
        Group {
            if UIImage(named: meal.photoName) != nil {
                Image(meal.photoName)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "fork.knife")
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.tertiarySystemFill))
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: 14, style: .continuous))
        .accessibilityHidden(true)
    }
}
