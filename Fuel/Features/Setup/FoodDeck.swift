import SwiftUI

/// One food at a time: swipe right for Like it, left for Not for me, or use the buttons.
/// When the deck is done, the setup's own Continue button takes over.
struct FoodDeck: View {
    @Binding var deck: FoodDeckState

    @State private var drag: CGSize = .zero
    @State private var leaving = false

    private let threshold: CGFloat = 100

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                SetupHeading(title: "Swipe the foods you like", detail: "Right for Like it, left for Not for me.")
                HStack {
                    Text(deck.current == nil ? "\(deck.count) of \(deck.count)" : "\(deck.position + 1) of \(deck.count)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        withAnimation(Motion.feedback) { deck.undo() }
                    } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                            .font(.subheadline.weight(.medium))
                    }
                    .buttonStyle(.plain)
                    .opacity(deck.canUndo ? 1 : 0.3)
                    .disabled(!deck.canUndo)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            if let food = deck.current, let ingredient = MealCatalog.ingredient(food) {
                cards(top: ingredient)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 24)
                    .frame(maxHeight: .infinity)
                SetupBottomBar {
                    HStack(spacing: 12) {
                        Button { finish(.dislike) } label: { Label("Not for me", systemImage: "xmark") }
                            .buttonStyle(OutlineButtonStyle())
                        Button { finish(.like) } label: { Label("Like it", systemImage: "checkmark") }
                            .buttonStyle(InkButtonStyle())
                    }
                    Button("Skip the rest") {
                        withAnimation(Motion.feedback) { deck.skipRest() }
                    }
                    .buttonStyle(PlainTextButtonStyle())
                }
            } else {
                finished
                    .padding(20)
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .sensoryFeedback(.selection, trigger: deck.position)
    }

    // MARK: Cards

    private func cards(top: Ingredient) -> some View {
        ZStack {
            if deck.position + 1 < deck.count, let next = MealCatalog.ingredient(deck.foods[deck.position + 1]) {
                FoodCard(ingredient: next)
                    .scaleEffect(0.94)
                    .offset(y: 14)
                    .accessibilityHidden(true)
            }
            FoodCard(ingredient: top)
                .overlay(alignment: .topLeading) { stamp(liking: true).opacity(likeAmount) }
                .overlay(alignment: .topTrailing) { stamp(liking: false).opacity(dislikeAmount) }
                .offset(drag)
                .rotationEffect(.degrees(Double(drag.width) / 20))
                .gesture(
                    DragGesture()
                        .onChanged { if !leaving { drag = $0.translation } }
                        .onEnded { value in
                            if value.translation.width > threshold { finish(.like) }
                            else if value.translation.width < -threshold { finish(.dislike) }
                            else { withAnimation(.smooth(duration: 0.3)) { drag = .zero } }
                        }
                )
                .id(top.id)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(top.name)
                .accessibilityHint("Swipe right if you like it, left if not")
                .accessibilityAction(named: "Like it") { finish(.like) }
                .accessibilityAction(named: "Not for me") { finish(.dislike) }
        }
    }

    private var likeAmount: Double { drag.width > 0 ? min(drag.width / threshold, 1) : 0 }
    private var dislikeAmount: Double { drag.width < 0 ? min(-drag.width / threshold, 1) : 0 }

    private func stamp(liking: Bool) -> some View {
        Text(liking ? "Like it" : "Not for me")
            .font(.headline)
            .foregroundStyle(liking ? Color(.systemBackground) : Color.primary)
            .padding(.horizontal, 16)
            .frame(height: 36)
            .background(liking ? Color.primary : Color(.systemBackground), in: .capsule)
            .padding(16)
            .accessibilityHidden(true)
    }

    private var finished: some View {
        let prefs = deck.prefs
        return VStack(alignment: .leading, spacing: 8) {
            Text("Your foods are set")
                .font(.title3.weight(.medium))
            Text("\(prefs.liked.count) you like · \(prefs.disliked.count) you skip")
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Text("You can change these any time in Settings.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 24, style: .continuous))
    }

    // MARK: Actions

    private func finish(_ choice: FoodChoice) {
        guard !leaving, deck.current != nil else { return }
        leaving = true
        withAnimation(.easeIn(duration: 0.2)) {
            drag = CGSize(width: choice == .like ? 600 : -600, height: drag.height)
        }
        Task {
            try? await Task.sleep(for: .milliseconds(200))
            deck.choose(choice)
            drag = .zero
            leaving = false
        }
    }
}

/// A food's photo with its name and photo credit.
struct FoodCard: View {
    let ingredient: Ingredient

    var body: some View {
        Color(.secondarySystemBackground)
            .overlay {
                Image(FoodPhotos.name(ingredient.id))
                    .resizable()
                    .scaledToFill()
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ingredient.name)
                        .font(.title2.weight(.semibold))
                    if let credit = FoodPhotos.credit(ingredient.id) {
                        Text(credit)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial)
            }
            .clipShape(.rect(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.1), radius: 12, y: 4)
    }
}
