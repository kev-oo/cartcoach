import SwiftData
import SwiftUI

/// The app's tabs. Home opens first and can switch to the others. New people see the setup first.
struct RootView: View {
    @State private var selection: AppTab = .today
    @Query private var savedPlans: [SavedPlan]
    @AppStorage(SetupKeys.done) private var setupDone = false
    /// Decided once on launch, so saving the first plan doesn't swap screens mid-setup.
    @State private var setupOpen: Bool?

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
        TabView(selection: $selection) {
            Tab("Today", systemImage: "house", value: .today) {
                TodayScreen(selection: $selection)
            }
            Tab("Scan", systemImage: "barcode.viewfinder", value: .scan) {
                ScanScreen()
            }
            Tab("Plan", systemImage: "calendar", value: .plan) {
                PlannerScreen()
            }
            Tab("Pantry", systemImage: "cart", value: .pantry) {
                PantryScreen()
            }
        }
        .fontDesign(.default)
    }
}

/// The tabs, so screens can switch to one another.
enum AppTab: Hashable {
    case today, scan, plan, pantry
}

#Preview {
    RootView()
        .modelContainer(PreviewSamples.container)
}
