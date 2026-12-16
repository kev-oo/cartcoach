import SwiftUI

/// A soft cool wash at the top of a page that fades into the background.
private struct PageWash: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.background(alignment: .top) {
            if colorScheme == .light {
                LinearGradient(colors: [Color(red: 0.91, green: 0.93, blue: 0.96), Color(.systemBackground)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 360)
                    .ignoresSafeArea()
            }
        }
        .background(Color(.systemBackground))
    }
}

extension View {
    /// The page background: a cool gray-white wash fading to white. Plain black in dark mode.
    func pageWash() -> some View { modifier(PageWash()) }
}

/// A 44 pt round white button with one icon, for the top corners of a page.
struct RoundIconButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    init(_ systemImage: String, label: String, action: @escaping () -> Void) {
        self.systemImage = systemImage
        self.label = label
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.body.weight(.medium))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .statCard(cornerRadius: 22)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// A white pill with an icon and a short value, like "$7.66" spent.
struct InfoPill: View {
    let systemImage: String
    let tint: Color
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .statCard(cornerRadius: 22)
    }
}
