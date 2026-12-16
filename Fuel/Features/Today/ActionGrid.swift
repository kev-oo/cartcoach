import SwiftUI

/// What the + button offers.
enum QuickAction: CaseIterable, Identifiable {
    case scan, label, plan, list

    var id: Self { self }

    var title: String {
        switch self {
        case .scan: "Scan barcode"
        case .label: "Read a label"
        case .plan: "Plan my week"
        case .list: "Shopping list"
        }
    }

    var icon: String {
        switch self {
        case .scan: "barcode.viewfinder"
        case .label: "list.bullet.rectangle.portrait"
        case .plan: "calendar"
        case .list: "checklist"
        }
    }
}

/// The screen dims and blurs, and four white tiles rise above the tab bar. The × closes it.
struct ActionGrid: View {
    let onPick: (QuickAction) -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.75)
                .overlay(Color.black.opacity(0.15))
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            VStack(spacing: 24) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible())], spacing: 16) {
                    ForEach(QuickAction.allCases) { action in
                        Button { onPick(action) } label: {
                            VStack(spacing: 12) {
                                Image(systemName: action.icon)
                                    .font(.system(size: 28, weight: .medium))
                                Text(action.title)
                                    .font(.body.weight(.semibold))
                                    .multilineTextAlignment(.center)
                            }
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, minHeight: 120)
                            .padding(12)
                            .background(Color(.systemBackground), in: .rect(cornerRadius: 24, style: .continuous))
                            .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 28)
                HStack {
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Color(.systemBackground))
                            .frame(width: 64, height: 64)
                            .background(Color.primary, in: .circle)
                            .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 24)
        }
        .fontDesign(.default)
    }
}
