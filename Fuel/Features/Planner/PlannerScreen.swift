import SwiftData
import SwiftUI

/// The Plan tab: pick a budget and get a week of meals, or see the week you already planned.
struct PlannerScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \SavedPlan.createdAt, order: .reverse) private var savedPlans: [SavedPlan]
    @Query private var overrides: [PriceOverride]

    @AppStorage(PlannerKeys.budget) private var budget = PlannerDefaults.budget
    @AppStorage(PlannerKeys.protein) private var protein = PlanGoals().proteinPerDay
    @AppStorage(PlannerKeys.caloriesLow) private var caloriesLow = PlanGoals().caloriesLow
    @AppStorage(PlannerKeys.caloriesHigh) private var caloriesHigh = PlanGoals().caloriesHigh
    @AppStorage(SetupKeys.foods) private var foods = ""

    @State private var makingNewPlan = false
    @State private var isPlanning = false
    @State private var editingGoals = false

    private var goals: PlanGoals {
        PlanGoals(proteinPerDay: protein, caloriesLow: caloriesLow, caloriesHigh: caloriesHigh).clamped()
    }

    private var current: (saved: SavedPlan, plan: WeekPlan)? {
        guard !makingNewPlan, let saved = savedPlans.first, let plan = saved.plan else { return nil }
        return (saved, plan)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let current {
                    PlanWeekView(saved: current.saved, plan: current.plan, prices: PriceBook(overrides), goals: goals) {
                        makingNewPlan = true
                    }
                } else {
                    PlanSetupView(budget: $budget, goals: goals, isPlanning: isPlanning,
                                  onEditGoals: { editingGoals = true }, onMake: makePlan)
                }
            }
            .sheet(isPresented: $editingGoals) {
                GoalsSheet(protein: $protein, caloriesLow: $caloriesLow, caloriesHigh: $caloriesHigh)
            }
        }
        // A plan saved by an older version can name meals the app no longer has. Drop it; setup shows.
        .task(id: savedPlans.map(\.persistentModelID)) {
            for saved in savedPlans where saved.plan == nil { context.delete(saved) }
        }
    }

    private func makePlan() {
        guard !isPlanning else { return }
        isPlanning = true
        let budget = budget, goals = goals, prices = PriceBook(overrides), foods = FoodPrefs(stored: foods)
        let seed = UInt64.random(in: .min ... .max)
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                MealPlanner().make(budget: budget, goals: goals, prices: prices, foods: foods, seed: seed)
            }.value
            SavedPlan.save(result, budget: budget, seed: seed, in: context)
            withAnimation(Motion.enter) {
                isPlanning = false
                makingNewPlan = false
            }
        }
    }
}

enum PlannerDefaults {
    /// The cheapest week the built-in meals allow at typical prices is about $50, so $55 fits from the start.
    static let budget: Double = 55
}

#Preview {
    PlannerScreen()
        .modelContainer(PreviewSamples.container)
}
