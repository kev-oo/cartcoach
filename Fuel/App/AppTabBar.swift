import SwiftUI

/// The bottom bar: Today, Plan and Pantry in a floating pill, and a black + beside it for actions.
struct AppTabBar: View {
    @Binding var selection: AppTab
    let onAdd: () -> Void

    private let items: [(tab: AppTab, title: String, icon: String)] = [
        (.today, "Today", "house"),
        (.plan, "Plan", "calendar"),
        (.pantry, "Pantry", "cart"),
    ]

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(items, id: \.tab) { item in
                    let selected = selection == item.tab
                    Button {
                        withAnimation(Motion.feedback) { selection = item.tab }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: item.icon)
                                .symbolVariant(selected ? .fill : .none)
                                .font(.system(size: 20, weight: .medium))
                                .frame(height: 24)
                            Text(item.title)
                                .font(.caption.weight(.medium))
                        }
                        .foregroundStyle(selected ? Color.primary : Color.secondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background {
                            if selected {
                                Capsule().fill(Color.primary.opacity(0.08))
                            }
                        }
                        .contentShape(.capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding(5)
            .background {
                Capsule()
                    .fill(.regularMaterial)
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
            }

            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color(.systemBackground))
                    .frame(width: 66, height: 66)
                    .background(Color.primary, in: .circle)
                    .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add")
            .accessibilityHint("Scan, read a label, plan or shop")
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
        .sensoryFeedback(.selection, trigger: selection)
        // The bar stays one row; VoiceOver and Large Content still read the full labels.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}
