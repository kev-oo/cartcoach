import SwiftUI

/// CartCoach's colors, taken from the app icon.
///
/// The screens stay neutral (system backgrounds and text). Forest green is the one accent
/// (`AccentColor` in the asset catalog). Gold and cream appear only in the viewfinder.
enum Brand {
    /// #1E4D3A, the icon's background. The viewfinder panel.
    static let forest = Color(red: 0.118, green: 0.302, blue: 0.227)
    /// #F2B544, the icon's speed lines. Viewfinder corners and scan line only.
    static let gold = Color(red: 0.949, green: 0.710, blue: 0.267)
    /// #F6F0E4. Text and drawings on the forest panel.
    static let cream = Color(red: 0.965, green: 0.941, blue: 0.894)
}

/// One easing for the whole app: smooth, no bounce. Short for feedback, a little longer for things that enter.
enum Motion {
    static let feedback = Animation.smooth(duration: 0.2)
    static let enter = Animation.smooth(duration: 0.4)
}

// MARK: - Buttons

/// The one main action on a screen: accent fill, 48 pt tall, 12 pt corners.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            // White in light mode, near-black in dark mode, where the accent turns light green.
            .foregroundStyle(isEnabled ? Color(.systemBackground) : Color.secondary)
            .padding(.horizontal, 20)
            .frame(height: 48)
            .background(isEnabled ? Color.accentColor : Color(.tertiarySystemFill), in: .rect(cornerRadius: 12))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Motion.feedback, value: configuration.isPressed)
            .animation(Motion.feedback, value: isEnabled)
    }
}

/// Small secondary actions, like sample products: a quiet fill, 36 pt tall, 10 pt corners.
struct QuietButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .foregroundStyle(.primary)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 10))
            .opacity(isEnabled ? 1 : 0.5)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Motion.feedback, value: configuration.isPressed)
    }
}

/// The second action next to a primary button: same size, quiet fill.
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 20)
            .frame(height: 48)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Motion.feedback, value: configuration.isPressed)
    }
}

// MARK: - Entrance

extension View {
    /// Fades the view in and lifts it 8 pt, once, when `shown` turns true.
    /// `order` staggers siblings by 50 ms. With Reduce Motion it only fades.
    func entrance(_ shown: Bool, order: Int) -> some View {
        modifier(Entrance(shown: shown, order: order))
    }
}

private struct Entrance: ViewModifier {
    let shown: Bool
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 8)
            .animation(Motion.enter.delay(Double(order) * 0.05), value: shown)
    }
}
