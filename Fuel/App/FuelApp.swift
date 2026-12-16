import SwiftData
import SwiftUI

@main
struct FuelApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [PantryItem.self, SavedPlan.self, PriceOverride.self, EatenMeal.self])
    }
}
