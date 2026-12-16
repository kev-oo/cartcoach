import SwiftData
import SwiftUI

/// The package price of every ingredient. Typical NRV prices until you set your own.
struct PricesScreen: View {
    @Environment(\.modelContext) private var context
    @Query private var overrides: [PriceOverride]

    @State private var editing: Ingredient?
    @State private var typed = ""

    var body: some View {
        let prices = PriceBook(overrides)
        List {
            ForEach(Aisle.allCases, id: \.self) { aisle in
                Section(aisle.title) {
                    ForEach(MealCatalog.ingredients.filter { $0.aisle == aisle }) { ingredient in
                        Button {
                            typed = ""
                            editing = ingredient
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(Self.title(ingredient))
                                    Text(prices.isCustom(ingredient) ? "Your price" : "Typical NRV price")
                                        .font(.subheadline)
                                        .foregroundStyle(prices.isCustom(ingredient) ? Color.accentColor : Color.secondary)
                                }
                                Spacer()
                                Text(Format.money(prices.packagePrice(ingredient)))
                                    .monospacedDigit()
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationTitle("Prices")
        .alert(editing.map(Self.title) ?? "", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } }),
               presenting: editing) { ingredient in
            TextField("Price", text: $typed)
                .keyboardType(.decimalPad)
            Button("Save") {
                if let price = Self.parse(typed) {
                    PriceOverride.set(price, for: ingredient.id, in: context)
                }
            }
            if prices.isCustom(ingredient) {
                Button("Use typical price", role: .destructive) {
                    PriceOverride.set(nil, for: ingredient.id, in: context)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { ingredient in
            Text("Typical NRV price: \(Format.money(ingredient.typicalPrice))")
        }
    }

    /// "Eggs, dozen"
    static func title(_ ingredient: Ingredient) -> String {
        "\(ingredient.name), \(ingredient.package)"
    }

    /// "2.50", "$2.50", "2,50" → 2.5. Anything else → nil.
    static func parse(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespaces)
        return Double(cleaned)
    }
}
