import SwiftData
import SwiftUI

/// Goal and weight, budget, store and foods, set in setup and changed here. Opened from the gear on Home.
struct SettingsScreen: View {
    @Binding var selection: AppTab

    @Environment(\.dismiss) private var dismiss
    @AppStorage(PlannerKeys.budget) private var budget = PlannerDefaults.budget
    @AppStorage(PlannerKeys.protein) private var protein = PlanGoals().proteinPerDay
    @AppStorage(PlannerKeys.caloriesLow) private var caloriesLow = PlanGoals().caloriesLow
    @AppStorage(PlannerKeys.caloriesHigh) private var caloriesHigh = PlanGoals().caloriesHigh
    @AppStorage(SetupKeys.goal) private var goal = ""
    @AppStorage(SetupKeys.weight) private var weight = SetupGoal.defaultWeight
    @AppStorage(SetupKeys.store) private var store = ""
    @AppStorage(SetupKeys.foods) private var foods = ""

    @State private var rerunning = false

    private var goals: PlanGoals {
        PlanGoals(proteinPerDay: protein, caloriesLow: caloriesLow, caloriesHigh: caloriesHigh).clamped()
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        GoalSettings(goal: $goal, weight: $weight,
                                     protein: $protein, caloriesLow: $caloriesLow, caloriesHigh: $caloriesHigh)
                    } label: {
                        row("Goal and weight", value: SetupGoal(rawValue: goal)?.title ?? "\(Format.wholeNumber(goals.proteinPerDay)) g protein")
                    }
                    NavigationLink {
                        settingsPage { BudgetStep(budget: $budget) }
                    } label: {
                        row("Budget", value: "\(PlanText.dollars(budget)) a week")
                    }
                    NavigationLink {
                        settingsPage {
                            StoreStep(store: Binding(get: { store.isEmpty ? nil : store }, set: { store = $0 ?? "" }))
                        }
                    } label: {
                        row("Store", value: store.isEmpty ? "None" : store)
                    }
                    NavigationLink {
                        FoodListScreen(stored: $foods)
                    } label: {
                        row("Foods", value: foodsSummary)
                    }
                } footer: {
                    Text("Changes apply to the next plan you make.")
                }
                Section {
                    Button("Run setup again") { rerunning = true }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $rerunning) {
                SetupFlow(onFinish: {
                    selection = .plan
                    rerunning = false
                    dismiss()
                }, onCancel: { rerunning = false })
            }
        }
    }

    private var foodsSummary: String {
        let prefs = FoodPrefs(stored: foods)
        if prefs.choices.isEmpty { return "All foods" }
        return "\(prefs.disliked.count) you skip, \(prefs.liked.count) you like"
    }

    private func row(_ title: String, value: String) -> some View {
        LabeledContent(title, value: value)
    }

    private func settingsPage<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView {
            content()
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
        }
        .fontDesign(.default)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The goal cards and the weight ruler. Either change resets protein and calories from the formula.
private struct GoalSettings: View {
    @Binding var goal: String
    @Binding var weight: Double
    @Binding var protein: Double
    @Binding var caloriesLow: Double
    @Binding var caloriesHigh: Double

    private var setupGoal: Binding<SetupGoal?> {
        Binding(get: { SetupGoal(rawValue: goal) }, set: { goal = $0?.rawValue ?? "" })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                GoalStep(goal: setupGoal)
                WeightStep(weight: $weight)
                Text(SetupText.aim(PlanGoals(proteinPerDay: protein, caloriesLow: caloriesLow, caloriesHigh: caloriesHigh)))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .fontDesign(.default)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: goal) { apply() }
        .onChange(of: weight) { apply() }
    }

    private func apply() {
        guard let picked = SetupGoal(rawValue: goal) else { return }
        let goals = picked.goals(weight: weight)
        protein = goals.proteinPerDay
        caloriesLow = goals.caloriesLow
        caloriesHigh = goals.caloriesHigh
    }
}

/// Every food with its choice, and a way to swipe through them again.
struct FoodListScreen: View {
    @Binding var stored: String

    @Query private var savedPlans: [SavedPlan]
    @State private var swiping = false
    @State private var deck = FoodDeckState(foods: [])

    private var prefs: FoodPrefs { FoodPrefs(stored: stored) }

    var body: some View {
        List {
            Section {
                Button("Swipe again") {
                    deck = FoodDeckState(foods: MealCatalog.ingredients.map(\.id), prefs: prefs)
                    swiping = true
                }
            } footer: {
                if !savedPlans.isEmpty {
                    Text("Your current week stays as it is. Make a new plan to use these.")
                }
            }
            let notes = MealSlot.allCases.compactMap { SetupText.slotNote($0, foods: prefs) }
            if !notes.isEmpty {
                Section {
                    ForEach(notes.indices, id: \.self) { index in
                        switch notes[index] {
                        case .empty(let text), .thin(let text):
                            Label(text, systemImage: "info.circle").foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section {
                ForEach(MealCatalog.ingredients, id: \.id) { ingredient in
                    HStack(spacing: 12) {
                        Image(FoodPhotos.name(ingredient.id))
                            .resizable()
                            .scaledToFill()
                            .frame(width: 44, height: 44)
                            .clipShape(.rect(cornerRadius: 10, style: .continuous))
                            .accessibilityHidden(true)
                        Text(ingredient.name)
                        Spacer()
                        Menu {
                            Picker(ingredient.name, selection: choice(for: ingredient.id)) {
                                Text("Like it").tag(FoodChoice?.some(.like))
                                Text("Neutral").tag(FoodChoice?.none)
                                Text("Not for me").tag(FoodChoice?.some(.dislike))
                            }
                        } label: {
                            Text(label(prefs.choices[ingredient.id]))
                                .foregroundStyle(prefs.choices[ingredient.id] == nil ? .secondary : .primary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Foods")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $swiping) {
            NavigationStack {
                FoodDeck(deck: $deck)
                    .fontDesign(.default)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { swiping = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                stored = deck.prefs.stored
                                swiping = false
                            }
                        }
                    }
            }
        }
    }

    private func label(_ choice: FoodChoice?) -> String {
        switch choice {
        case .like: "Like it"
        case .dislike: "Not for me"
        case nil: "Neutral"
        }
    }

    private func choice(for id: String) -> Binding<FoodChoice?> {
        Binding(get: { prefs.choices[id] }, set: { new in
            var updated = prefs
            updated.choices[id] = new
            stored = updated.stored
        })
    }
}
