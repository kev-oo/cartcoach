import SwiftUI

/// The app's two tabs. New areas (Today, History) get added here as they're built.
struct RootView: View {
    var body: some View {
        TabView {
            Tab("Scan", systemImage: "barcode.viewfinder") {
                ScanScreen()
            }
            Tab("Pantry", systemImage: "cart") {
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
