import SwiftUI

/// The app's tabs. Home opens first and can switch to the others.
struct RootView: View {
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house", value: .home) {
                HomeScreen(selection: $selection)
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
        .fontDesign(.rounded)
    }
}

#Preview {
    RootView()
        .modelContainer(PreviewSamples.container)
}
