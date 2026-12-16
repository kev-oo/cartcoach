import SwiftData
import SwiftUI

/// The first-launch setup: welcome, goal, weight, daily aim, budget, store, foods, summary, then the first
/// week is built and the Plan tab opens.
struct SetupFlow: View {
    var onFinish: () -> Void
    /// When set (setup run again from Settings), the welcome screen shows a close button.
    var onCancel: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Query private var overrides: [PriceOverride]

    @AppStorage(PlannerKeys.budget) private var savedBudget = PlannerDefaults.budget
    @AppStorage(PlannerKeys.protein) private var savedProtein = PlanGoals().proteinPerDay
    @AppStorage(PlannerKeys.caloriesLow) private var savedCaloriesLow = PlanGoals().caloriesLow
    @AppStorage(PlannerKeys.caloriesHigh) private var savedCaloriesHigh = PlanGoals().caloriesHigh
    @AppStorage(SetupKeys.done) private var savedDone = false
    @AppStorage(SetupKeys.goal) private var savedGoal = ""
    @AppStorage(SetupKeys.weight) private var savedWeight = SetupGoal.defaultWeight
    @AppStorage(SetupKeys.store) private var savedStore = ""
    @AppStorage(SetupKeys.foods) private var savedFoods = ""

    @State private var step: Step = .welcome
    @State private var forward = true
    @State private var goal: SetupGoal?
    @State private var weight = SetupGoal.defaultWeight
    @State private var budget = PlannerDefaults.budget
    @State private var store: String?
    @State private var deck = FoodDeckState(foods: MealCatalog.ingredients.map(\.id))

    enum Step: Int, CaseIterable {
        case welcome, goal, weight, aim, budget, store, foods, done, building
    }

    private var goals: PlanGoals { (goal ?? .buildMuscle).goals(weight: weight) }

    private var blocked: Bool {
        MealSlot.allCases.contains { slot in
            if case .empty = SetupText.slotNote(slot, foods: deck.prefs) { return true }
            return false
        }
    }

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            switch step {
            case .welcome:
                WelcomeStep { go(to: .goal) }
                    .overlay(alignment: .topLeading) {
                        if let onCancel {
                            Button(action: onCancel) {
                                Image(systemName: "xmark")
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .frame(width: 44, height: 44)
                                    .background(Color(.secondarySystemBackground), in: .circle)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Close")
                            .padding(.horizontal, 20)
                            .padding(.top, 10)
                        }
                    }
                    .transition(.opacity)
            case .building:
                BuildingStep(goals: goals, budget: budget, work: buildWeek, onDone: onFinish)
                    .transition(.opacity)
            default:
                question
            }
        }
        .fontDesign(.default)
    }

    // MARK: Question screens

    private var question: some View {
        VStack(spacing: 0) {
            SetupTopBar(progress: Double(step.rawValue) / Double(Step.done.rawValue)) { back() }
            Group {
                if step == .foods {
                    FoodDeck(deck: $deck)
                } else {
                    ScrollView {
                        content
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            .padding(.bottom, 32)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            }
            .id(step)
            .transition(.push(from: forward ? .trailing : .leading))
            .frame(maxHeight: .infinity, alignment: .top)
            .clipped()
            bottomBar
        }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .goal: GoalStep(goal: $goal)
        case .weight: WeightStep(weight: $weight)
        case .aim: AimStep(goal: goal ?? .buildMuscle, goals: goals)
        case .budget: BudgetStep(budget: $budget)
        case .store: StoreStep(store: $store)
        case .done: SetupDoneStep(goals: goals, budget: budget, store: store, deck: $deck)
        default: EmptyView()
        }
    }

    @ViewBuilder private var bottomBar: some View {
        switch step {
        case .goal:
            SetupBottomBar { continueButton(to: .weight).disabled(goal == nil) }
        case .weight:
            SetupBottomBar { continueButton(to: .aim) }
        case .aim:
            SetupBottomBar { continueButton(to: .budget) }
        case .budget:
            SetupBottomBar { continueButton(to: .store) }
        case .store:
            SetupBottomBar {
                continueButton(to: .foods).disabled(store == nil)
                Button("Skip") {
                    store = nil
                    go(to: .foods)
                }
                .buttonStyle(PlainTextButtonStyle())
            }
        case .foods where deck.current == nil:
            SetupBottomBar { continueButton(to: .done) }
        case .done:
            SetupBottomBar {
                Button("Build my week") { go(to: .building) }
                    .buttonStyle(InkButtonStyle())
                    .disabled(blocked)
            }
        default:
            EmptyView()
        }
    }

    private func continueButton(to next: Step) -> some View {
        Button("Continue") { go(to: next) }
            .buttonStyle(InkButtonStyle())
    }

    // MARK: Moving and saving

    private func go(to next: Step) {
        forward = next.rawValue > step.rawValue
        withAnimation(Motion.enter) { step = next }
    }

    private func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        go(to: previous)
    }

    /// Saves every answer where the rest of the app reads it, then plans and saves the first week.
    private func buildWeek() async {
        let goals = goals
        savedBudget = budget
        savedProtein = goals.proteinPerDay
        savedCaloriesLow = goals.caloriesLow
        savedCaloriesHigh = goals.caloriesHigh
        savedGoal = (goal ?? .buildMuscle).rawValue
        savedWeight = weight
        savedStore = store ?? ""
        savedFoods = deck.prefs.stored
        await PlanMaking.makeAndSave(budget: budget, goals: goals, prices: PriceBook(overrides),
                                     foods: deck.prefs, in: context)
        savedDone = true
    }
}

#Preview {
    SetupFlow {}
        .modelContainer(PreviewSamples.container)
}
