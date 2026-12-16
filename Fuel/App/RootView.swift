import SwiftData
import SwiftUI

/// The app's tabs. Home opens first and can switch to the others. New people see the setup first.
struct RootView: View {
    @State private var selection: AppTab = .today
    @Query(sort: \SavedPlan.createdAt, order: .reverse) private var savedPlans: [SavedPlan]
    @Query private var overrides: [PriceOverride]
    @AppStorage(SetupKeys.done) private var setupDone = false
    /// Decided once on launch, so saving the first plan doesn't swap screens mid-setup.
    @State private var setupOpen: Bool?
    @State private var showingActions = false
    @State private var scanning = false
    @State private var readingLabel = false
    @State private var showingList = false

    private var needsSetup: Bool {
        SetupText.needsSetup(done: setupDone, hasSavedPlan: !savedPlans.isEmpty)
    }

    var body: some View {
        Group {
            if setupOpen ?? needsSetup {
                SetupFlow {
                    selection = .plan
                    withAnimation(Motion.enter) { setupOpen = false }
                }
                .transition(.opacity)
            } else {
                tabs
            }
        }
        .onAppear {
            guard setupOpen == nil else { return }
            setupOpen = needsSetup
            #if DEBUG
            // Launch with `-showSetup YES` to see the setup again without deleting the app.
            if UserDefaults.standard.bool(forKey: "showSetup") { setupOpen = true }
            #endif
            // People who planned before setup existed keep their settings and skip it for good.
            if !needsSetup { setupDone = true }
        }
    }

    private var tabs: some View {
        // All three tabs stay alive (each keeps its own navigation); only the picked one shows.
        ZStack {
            tab(.today) { TodayScreen(selection: $selection) }
            tab(.plan) { PlannerScreen() }
            tab(.pantry) { PantryScreen() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AppTabBar(selection: $selection) {
                withAnimation(Motion.enter) { showingActions = true }
            }
            .opacity(showingActions ? 0 : 1)
        }
        .fontDesign(.default)
        .overlay {
            if showingActions {
                ActionGrid(onPick: pick) {
                    withAnimation(Motion.enter) { showingActions = false }
                }
                .transition(.opacity)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: showingActions)
        .fullScreenCover(isPresented: $scanning) {
            ScanSheet()
        }
        .sheet(isPresented: $readingLabel) {
            NavigationStack {
                ProductScreen(product: FoodProduct(barcode: "", name: ""))
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { readingLabel = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $showingList) {
            if let saved = savedPlans.first, let plan = saved.plan {
                NavigationStack {
                    ShoppingListScreen(saved: saved, plan: plan, prices: PriceBook(overrides))
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Close") { showingList = false }
                            }
                        }
                }
            }
        }
    }

    private func tab<Content: View>(_ value: AppTab, @ViewBuilder content: () -> Content) -> some View {
        content()
            .opacity(selection == value ? 1 : 0)
            .allowsHitTesting(selection == value)
            .accessibilityHidden(selection != value)
    }

    private func pick(_ action: QuickAction) {
        withAnimation(Motion.enter) { showingActions = false }
        switch action {
        case .scan: scanning = true
        case .label: readingLabel = true
        case .plan: selection = .plan
        case .list:
            if savedPlans.first?.plan != nil { showingList = true } else { selection = .plan }
        }
    }
}

/// The tabs, so screens can switch to one another.
enum AppTab: Hashable {
    case today, plan, pantry
}

#Preview {
    RootView()
        .modelContainer(PreviewSamples.container)
}
