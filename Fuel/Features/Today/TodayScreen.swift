import SwiftData
import SwiftUI

/// The first tab: the week's days, what's left of today's aims, the money side, and today's planned meals.
struct TodayScreen: View {
    @Binding var selection: AppTab

    @Query(sort: \SavedPlan.createdAt, order: .reverse) private var savedPlans: [SavedPlan]
    @Query private var overrides: [PriceOverride]
    @Query private var pantry: [PantryItem]
    @Query private var eaten: [EatenMeal]
    @AppStorage(PlannerKeys.budget) private var budget = PlannerDefaults.budget
    @AppStorage(PlannerKeys.protein) private var protein = PlanGoals().proteinPerDay
    @AppStorage(PlannerKeys.caloriesLow) private var caloriesLow = PlanGoals().caloriesLow
    @AppStorage(PlannerKeys.caloriesHigh) private var caloriesHigh = PlanGoals().caloriesHigh

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var now = Date.now
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    @State private var page = 0
    @State private var showingSettings = false
    @State private var tickCount = 0

    private var today: Date { Calendar.current.startOfDay(for: now) }
    private var goals: PlanGoals {
        PlanGoals(proteinPerDay: protein, caloriesLow: caloriesLow, caloriesHigh: caloriesHigh).clamped()
    }
    private var prices: PriceBook { PriceBook(overrides) }
    private var saved: SavedPlan? { savedPlans.first }
    private var plan: WeekPlan? { saved?.plan }
    private var isFuture: Bool { selectedDay > today }

    private func eatenOn(_ day: Date) -> [EatenMeal] { eaten.filter { $0.day == day } }

    var body: some View {
        let aims = MacroAims(goals: goals)
        let dayEaten = eatenOn(selectedDay)
        let eatenMacros = DayLog.eaten(dayEaten.map(\.macros))
        let planned = plan.map { Macros.day(PlanText.dayIndex(of: selectedDay), in: $0) } ?? .zero
        let week = WeekSummary.lastSevenDays(pantry, now: now)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header(week)
                    WeekStripView(days: WeekStrip.days(containing: now), selected: $selectedDay, today: today) { day in
                        let calories = DayLog.eaten(eatenOn(day).map(\.macros)).calories
                        return calories > 0 ? calories / max(aims.calories, 1) : nil
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    stats(aims: aims, eaten: eatenMacros, planned: planned, eatenCount: dayEaten.count, week: week)
                    meals(dayEaten)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .pageWash()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingSettings) {
                SettingsScreen(selection: $selection)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: tickCount)
            // Move to the new day if the app sat in the background past midnight.
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                let wasToday = selectedDay == today
                now = .now
                if wasToday { selectedDay = today }
            }
        }
    }

    // MARK: Header

    @ViewBuilder
    private func header(_ week: WeekSummary) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) {
                brand
                HStack(spacing: 8) {
                    spendPill(week)
                    Spacer(minLength: 0)
                    RoundIconButton("gearshape", label: "Settings") { showingSettings = true }
                }
            }
        } else {
            HStack(spacing: 8) {
                brand
                Spacer(minLength: 8)
                spendPill(week)
                RoundIconButton("gearshape", label: "Settings") { showingSettings = true }
            }
        }
    }

    private var brand: some View {
        HStack(spacing: 8) {
            Image("BrandMark")
                .resizable()
                .frame(width: 32, height: 32)
                .clipShape(.rect(cornerRadius: 8, style: .continuous))
                .accessibilityHidden(true)
            Text("CartCoach")
                .font(.title2.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private func spendPill(_ week: WeekSummary) -> some View {
        Button {
            selection = .pantry
        } label: {
            InfoPill(systemImage: "dollarsign", tint: Brand.gold, text: Format.money(week.spent))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Spent in the last 7 days, \(Format.money(week.spent))")
        .accessibilityHint("Opens your pantry")
    }

    // MARK: Stats

    @ViewBuilder
    private func stats(aims: MacroAims, eaten: Macros, planned: Macros, eatenCount: Int, week: WeekSummary) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 12) {
                ringsPage(aims: aims, eaten: eaten, planned: planned)
                moneyPage(eatenCount: eatenCount, week: week)
            }
        } else {
            VStack(spacing: 12) {
                TabView(selection: $page) {
                    ringsPage(aims: aims, eaten: eaten, planned: planned)
                        .padding(.horizontal, 2)
                        .padding(.vertical, 12)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .tag(0)
                    moneyPage(eatenCount: eatenCount, week: week)
                        .padding(.horizontal, 2)
                        .padding(.vertical, 12)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 348)
                .padding(.horizontal, -2)
                .padding(.vertical, -12)
                PageDots(count: 2, current: page)
            }
        }
    }

    private func ringsPage(aims: MacroAims, eaten: Macros, planned: Macros) -> some View {
        let small: [Macro] = [.protein, .carbs, .fat]
        return VStack(spacing: 12) {
            ring(.calories, aims: aims, eaten: eaten, planned: planned, wide: true)
            if typeSize.isAccessibilitySize {
                ForEach(small, id: \.self) { macro in
                    ring(macro, aims: aims, eaten: eaten, planned: planned, wide: true)
                }
            } else {
                HStack(spacing: 12) {
                    ForEach(small, id: \.self) { macro in
                        ring(macro, aims: aims, eaten: eaten, planned: planned, wide: false)
                    }
                }
            }
        }
    }

    private func ring(_ macro: Macro, aims: MacroAims, eaten: Macros, planned: Macros, wide: Bool) -> RingCard {
        let aim = macro.value(in: aims)
        if isFuture {
            let value = macro.value(in: planned)
            return RingCard(macro: macro, value: value, progress: MacroAims.progress(value, of: aim),
                            caption: "\(macro.title) planned", wide: wide)
        }
        let had = macro.value(in: eaten)
        let over = DayLog.over(aim: aim, eaten: had)
        return RingCard(macro: macro, value: over > 0 ? over : DayLog.left(aim: aim, eaten: had),
                        progress: MacroAims.progress(had, of: aim),
                        caption: "\(macro.title) \(over > 0 ? "over" : "left")", wide: wide)
    }

    private func moneyPage(eatenCount: Int, week: WeekSummary) -> some View {
        let planBudget = saved?.budget ?? budget
        let share = planBudget > 0 ? min(week.spent / planBudget, 1) : 0
        let mealCount = plan == nil ? 0 : MealSlot.allCases.count
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 12) {
            layout {
                StatCard(icon: "dollarsign", tint: Brand.gold, label: "Spent, 7 days", value: Format.money(week.spent), vertical: true)
                    .statCard(cornerRadius: 20)
                StatCard(icon: Macro.protein.icon, tint: Macro.protein.tint, label: "Protein per $1",
                         value: week.gramsPerDollar.map { "\(Format.wholeNumber($0)) g" } ?? "–", vertical: true)
                    .statCard(cornerRadius: 20)
                StatCard(icon: "fork.knife", tint: .primary, label: "Meals eaten",
                         value: "\(eatenCount) of \(mealCount)", vertical: true)
                    .statCard(cornerRadius: 20)
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Weekly budget")
                        .font(.headline)
                    Spacer()
                    Text("\(Format.money(week.spent)) of \(PlanText.dollars(planBudget))")
                        .font(.headline.monospacedDigit())
                }
                ProgressView(value: share)
                    .tint(week.spent > planBudget ? .red : Brand.gold)
                    .scaleEffect(y: 1.5)
                Text(budgetNote(spent: week.spent, budget: planBudget, items: week.itemCount))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .statCard(cornerRadius: 24)
            .accessibilityElement(children: .combine)
        }
    }

    private func budgetNote(spent: Double, budget: Double, items: Int) -> String {
        if items == 0 { return "Tap Bought it on a product you buy, and your spending adds up here." }
        if spent > budget { return "\(Format.money(spent - budget)) over your budget in the last 7 days." }
        return "\(Format.money(budget - spent)) left to spend this week."
    }

    // MARK: Meals

    @ViewBuilder
    private func meals(_ dayEaten: [EatenMeal]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(mealsTitle)
                .font(.title2.weight(.bold))
                .padding(.top, 12)
            if let saved, let plan {
                let dayIndex = PlanText.dayIndex(of: selectedDay)
                ForEach(MealSlot.allCases, id: \.self) { slot in
                    let record = dayEaten.first { $0.slot == slot.rawValue }
                    if let meal = record.flatMap({ MealCatalog.meal($0.mealID) }) ?? plan.meal(day: dayIndex, slot: slot) {
                        TodayMealRow(slot: slot, meal: meal, cost: record?.cost ?? meal.cost(with: prices),
                                     eatenAt: record?.eatenAt, canTick: !isFuture) {
                            withAnimation(Motion.feedback) {
                                EatenLog.toggle(meal, slot: slot, cost: meal.cost(with: prices), on: selectedDay,
                                                now: .now, in: context)
                            }
                            tickCount += 1
                        } destination: {
                            RecipeScreen(saved: saved, target: SwapTarget(day: dayIndex, slot: slot), prices: prices, goals: goals)
                        }
                    }
                }
            } else {
                EmptyPlanCard { selection = .plan }
            }
        }
    }

    private var mealsTitle: String {
        if selectedDay == today { return "Today's meals" }
        let name = selectedDay.formatted(.dateTime.weekday(.wide))
        return isFuture ? "Planned for \(name)" : "\(name)'s meals"
    }
}

/// Small page dots under a pager.
struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { index in
                Circle()
                    .fill(index == current ? Color.primary : Color.clear)
                    .overlay(Circle().strokeBorder(Color.primary.opacity(index == current ? 0 : 0.35), lineWidth: 1))
                    .frame(width: 8, height: 8)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(Motion.feedback, value: current)
        .accessibilityHidden(true)
    }
}

/// No plan yet: three meal photos stacked like cards, and the way to the planner.
private struct EmptyPlanCard: View {
    let onPlan: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                ForEach(Array(["meal-turkey-chili", "meal-chicken-rice-bowl", "meal-overnight-oats"].enumerated()), id: \.offset) { index, name in
                    Image(name)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 96, height: 96)
                        .clipShape(.rect(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white, lineWidth: 3))
                        .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
                        .rotationEffect(.degrees(Double(index - 1) * 8))
                        .offset(x: Double(index - 1) * 56)
                }
            }
            .frame(height: 120)
            .accessibilityHidden(true)
            Text("Plan a week of meals that fits your budget, then tick them off here as you eat.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Make a plan", action: onPlan)
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .statCard(cornerRadius: 24)
    }
}

#Preview {
    TodayScreen(selection: .constant(.today))
        .modelContainer(PreviewSamples.container)
}
