import SwiftData
import SwiftUI

/// Everything the user has bought, ranked by protein per dollar.
struct PantryScreen: View {
    @Query(sort: \PantryItem.boughtAt, order: .reverse) private var items: [PantryItem]
    @Environment(\.modelContext) private var modelContext

    /// Best value first; items without a value sink to the bottom.
    private var ranked: [PantryItem] {
        PantryItem.ranked(items)
    }

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    ContentUnavailableView {
                        Label("Your pantry is empty", systemImage: "cart")
                    } description: {
                        Text("Scan something you buy and tap Bought it. Your best protein buys will rank here.")
                    }
                } else {
                    List {
                        Section("Most protein per dollar first") {
                            ForEach(ranked) { PantryRow(item: $0) }
                                .onDelete(perform: delete)
                        }
                    }
                }
            }
            .navigationTitle("Pantry")
        }
    }

    private func delete(at offsets: IndexSet) {
        let shown = ranked
        for index in offsets {
            modelContext.delete(shown[index])
        }
    }
}

/// One pantry item: grade, name, price and protein, and grams per dollar.
struct PantryRow: View {
    let item: PantryItem

    var body: some View {
        let value = item.value
        HStack(spacing: 12) {
            GradeBadge(grade: value.grade)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                Text(([Format.money(item.price), "\(Format.grams(value.totalProtein)) protein", item.store].compactMap { $0 }).joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if let gramsPerDollar = value.gramsPerDollar {
                VStack(alignment: .trailing, spacing: 0) {
                    HStack(spacing: 4) {
                        Image(systemName: Macro.protein.icon)
                            .font(.caption)
                            .foregroundStyle(Macro.protein.tint)
                            .accessibilityHidden(true)
                        Text(Format.wholeNumber(gramsPerDollar))
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                    }
                    Text("g per $1")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

#Preview("With items") {
    PantryScreen()
        .modelContainer(PreviewSamples.container)
}

#Preview("Empty") {
    PantryScreen()
        .modelContainer(for: PantryItem.self, inMemory: true)
}
