import SwiftUI

/// The first screen: three meals fanned out, one with its real numbers, and Get started.
struct WelcomeStep: View {
    let onStart: () -> Void

    @State private var fanned = false

    private let photos = ["overnight-oats", "chicken-rice-bowl", "turkey-chili"]

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)
            hero
            Spacer(minLength: 32)
            VStack(spacing: 32) {
                Text("Hit your protein on a grocery budget")
                    .font(.system(size: 34, weight: .semibold))
                    .tracking(-0.4)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Get started", action: onStart)
                    .buttonStyle(InkButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .onAppear {
            withAnimation(Motion.enter.delay(0.15)) { fanned = true }
        }
    }

    private var hero: some View {
        ZStack {
            photo(photos[0]).rotationEffect(.degrees(fanned ? -10 : 0)).offset(x: fanned ? -84 : 0, y: fanned ? 16 : 0)
            photo(photos[2]).rotationEffect(.degrees(fanned ? 10 : 0)).offset(x: fanned ? 84 : 0, y: fanned ? 16 : 0)
            photo(photos[1])
                .overlay(alignment: .bottom) { factsCard.padding(12) }
        }
        .frame(height: 360)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Meals from the plan, like a chicken rice bowl")
    }

    private func photo(_ mealID: String) -> some View {
        Color(.secondarySystemBackground)
            .overlay {
                Image("meal-\(mealID)")
                    .resizable()
                    .scaledToFill()
            }
            .frame(width: 210, height: 290)
            .clipShape(.rect(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 16, y: 8)
    }

    /// "Chicken rice bowl" over "48 g protein · $2.10" from the catalog at typical prices.
    @ViewBuilder private var factsCard: some View {
        if let meal = MealCatalog.meal("chicken-rice-bowl") {
            VStack(alignment: .leading, spacing: 2) {
                Text(meal.name)
                    .font(.subheadline.weight(.medium))
                Text("\(Format.wholeNumber(meal.protein)) g protein · \(Format.money(meal.cost(with: PriceBook())))")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: .rect(cornerRadius: 14, style: .continuous))
        }
    }
}
