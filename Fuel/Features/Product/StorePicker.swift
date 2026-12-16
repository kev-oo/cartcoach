import SwiftUI

/// A sideways row of store chips. Tapping the selected chip clears it; "Other" asks for a name.
struct StorePicker: View {
    let choices: [String]
    @Binding var selection: String?

    @State private var addingStore = false
    @State private var newStore = ""

    var body: some View {
        ScrollViewReader { scroller in
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(choices, id: \.self) { store in
                    let isSelected = store == selection
                    Button(store) {
                        selection = isSelected ? nil : store
                    }
                    .buttonStyle(StoreChipStyle(isSelected: isSelected))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .id(store)
                }
                Button {
                    newStore = ""
                    addingStore = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("Other")
                    }
                }
                .buttonStyle(StoreChipStyle(isSelected: false))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .scrollClipDisabled()
        // Keep the chosen store in view, like a preselected Target at the far end.
        .onAppear { scroller.scrollTo(selection, anchor: .center) }
        .onChange(of: selection) { _, store in
            withAnimation(Motion.enter) { scroller.scrollTo(store, anchor: .center) }
        }
        }
        .sensoryFeedback(.selection, trigger: selection)
        .alert("Add a store", isPresented: $addingStore) {
            TextField("Store name", text: $newStore)
                .textInputAutocapitalization(.words)
            Button("Add") {
                if let store = Stores.normalized(newStore) { selection = store }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It's saved for next time.")
        }
    }
}

/// Accent fill when selected, a quiet fill otherwise. 36 pt tall, 10 pt corners, like the sample chips.
private struct StoreChipStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(isSelected ? .medium : .regular))
            .foregroundStyle(isSelected ? Color(.systemBackground) : Color.primary)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(isSelected ? Color.accentColor : Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Motion.feedback, value: configuration.isPressed)
            .animation(Motion.feedback, value: isSelected)
    }
}

/// Your latest price at each store for this product, cheapest first.
struct StorePriceList: View {
    let prices: [StorePrice]

    var body: some View {
        ForEach(prices) { price in
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(price.store)
                    Text(price.boughtAt.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if price == prices.first {
                    Text("Cheapest")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.tint)
                }
                Text(Format.money(price.price))
                    .monospacedDigit()
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// "$0.30 cheaper at Aldi than Walmart".
    static func summary(of prices: [StorePrice]) -> String? {
        guard let cheapest = prices.first, let priciest = prices.last, prices.count >= 2 else { return nil }
        let difference = priciest.price - cheapest.price
        guard difference >= 0.01 else { return "Same price at every store you've tried." }
        return "\(Format.money(difference)) cheaper at \(cheapest.store) than \(priciest.store)."
    }
}
