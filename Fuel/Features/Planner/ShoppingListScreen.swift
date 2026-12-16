import SwiftData
import SwiftUI

/// Everything the week needs, in whole packages, grouped by aisle. Checkmarks are saved.
struct ShoppingListScreen: View {
    let saved: SavedPlan
    let plan: WeekPlan
    let prices: PriceBook

    @Environment(\.modelContext) private var context
    @Query private var pantry: [PantryItem]
    @AppStorage(SetupKeys.store) private var setupStore = ""

    var body: some View {
        let items = ShoppingList.items(for: plan, prices: prices)
        let total = items.map(\.cost).reduce(0, +)
        List {
            if let store = Stores.mostUsed(in: pantry, fallback: setupStore.isEmpty ? nil : setupStore) {
                Section {
                    Label("Your usual store: \(store)", systemImage: "storefront")
                        .foregroundStyle(.secondary)
                }
            }
            ForEach(Aisle.allCases, id: \.self) { aisle in
                let inAisle = items.filter { $0.ingredient.aisle == aisle }
                if !inAisle.isEmpty {
                    Section(aisle.title) {
                        ForEach(inAisle) { item in
                            row(item)
                        }
                    }
                }
            }
            Section {
                HStack {
                    Text("Total")
                        .font(.body.weight(.medium))
                    Spacer()
                    Text(Format.money(total))
                        .font(.body.weight(.medium).monospacedDigit())
                }
            } footer: {
                Text("Typical NRV prices unless you set your own in Prices.")
            }
        }
        .navigationTitle("Shopping list")
    }

    private func row(_ item: ShoppingItem) -> some View {
        let isChecked = saved.checked.contains(item.id)
        return Button {
            withAnimation(Motion.feedback) {
                if isChecked {
                    saved.checked.removeAll { $0 == item.id }
                } else {
                    saved.checked.append(item.id)
                }
            }
            try? context.save()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isChecked ? Color.accentColor : Color.secondary)
                    .contentTransition(.symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.ingredient.name)
                        .strikethrough(isChecked)
                    Text("\(item.packages) × \(item.ingredient.package)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(isChecked ? .secondary : .primary)
                Spacer()
                Text(Format.money(item.cost))
                    .monospacedDigit()
                    .foregroundStyle(isChecked ? .secondary : .primary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChecked ? .isSelected : [])
    }
}
