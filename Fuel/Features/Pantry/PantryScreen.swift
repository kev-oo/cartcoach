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
            List {
                Section {
                    Text("Pantry")
                        .font(.largeTitle.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 4, trailing: 20))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    if let best = PantryItem.bestBuy(in: items) {
                        BestBuyCard(item: best)
                            .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                if items.isEmpty {
                    ContentUnavailableView {
                        Label("Your pantry is empty", systemImage: "cart")
                    } description: {
                        Text("Scan something you buy and tap Bought it. Your best protein buys will rank here.")
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    Section {
                        ForEach(ranked) { item in
                            PantryRow(item: item)
                                .padding(16)
                                .statCard(cornerRadius: 20)
                                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                        .onDelete(perform: delete)
                    } header: {
                        Text("Most protein per dollar first")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .textCase(nil)
                            .padding(.leading, 4)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contentMargins(.bottom, 24, for: .scrollContent)
            .pageWash()
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func delete(at offsets: IndexSet) {
        let shown = ranked
        for index in offsets {
            modelContext.delete(shown[index])
        }
    }
}

/// One pantry item: name, price and protein on the left; grams per dollar and the grade on the right.
struct PantryRow: View {
    let item: PantryItem

    var body: some View {
        let value = item.value
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.body.weight(.semibold))
                    .lineLimit(2)
                HStack(spacing: 4) {
                    Image(systemName: Macro.protein.icon)
                        .font(.caption)
                        .foregroundStyle(Macro.protein.tint)
                        .accessibilityHidden(true)
                    Text(detail(value))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
                if let store = item.store {
                    Text(store)
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            GradeBadge(grade: value.grade)
        }
        .accessibilityElement(children: .combine)
    }

    private func detail(_ value: ProteinValue) -> String {
        let perDollar = value.gramsPerDollar.map { "\(Format.wholeNumber($0)) g per $1" } ?? "\(Format.grams(value.totalProtein)) protein"
        return "\(perDollar) · \(Format.money(item.price))"
    }
}

/// The pantry's top buy: big grade, the name, and its protein per dollar.
private struct BestBuyCard: View {
    let item: PantryItem

    var body: some View {
        let value = item.value
        HStack(spacing: 16) {
            GradeBadge(grade: value.grade, size: .large)
            VStack(alignment: .leading, spacing: 4) {
                Text("Best buy")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(item.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(3)
                if let perDollar = value.gramsPerDollar {
                    Text("\(Format.wholeNumber(perDollar)) g protein per $1")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .statCard(cornerRadius: 24)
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
