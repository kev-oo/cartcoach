import SwiftUI

// The setup's look: one question per screen, a round back button beside a thin progress bar, a large
// heading with a gray line under it, bordered cards with a radio, and a pill button pinned to the bottom.

/// The question at the top of a setup screen.
struct SetupHeading: View {
    let title: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 32, weight: .semibold))
                .tracking(-0.4)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Back on the left, how far along on the right.
struct SetupTopBar: View {
    let progress: Double
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: 24) {
            Button(action: onBack) {
                Image(systemName: "arrow.left")
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .background(Color(.secondarySystemBackground), in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemGray5))
                    Capsule().fill(Color.primary)
                        .frame(width: max(8, geo.size.width * progress))
                }
            }
            .frame(height: 4)
            .animation(Motion.enter, value: progress)
            .accessibilityElement()
            .accessibilityLabel("Setup progress")
            .accessibilityValue("\(Int((progress * 100).rounded())) percent")
        }
        .padding(.horizontal, 20)
        .frame(height: 64)
    }
}

/// The main action: a dark pill, gray while it can't be used yet.
struct InkButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(isEnabled ? Color(.systemBackground) : .white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(isEnabled ? Color.primary : Color(.systemGray3), in: .capsule)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(Motion.feedback, value: configuration.isPressed)
            .animation(Motion.feedback, value: isEnabled)
    }
}

/// A second choice beside the main one: an outlined pill.
struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Color(.systemBackground), in: .capsule)
            .overlay { Capsule().strokeBorder(Color.primary.opacity(0.15), lineWidth: 1.5) }
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(Motion.feedback, value: configuration.isPressed)
    }
}

/// A plain word under the main button, like Skip.
struct PlainTextButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

/// The strip at the bottom that holds the buttons.
struct SetupBottomBar<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 8) { content }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 8)
            .background(Color(.systemBackground))
            .overlay(alignment: .top) { Divider() }
    }
}

/// One answer: an icon in a soft circle, the words, and a radio.
struct OptionCard: View {
    let icon: String
    let title: String
    var detail: String?
    let isSelected: Bool
    let action: () -> Void

    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.title3.weight(.medium))
                    .frame(width: 48, height: 48)
                    .background(Color(.secondarySystemBackground), in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                    if let detail {
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Radio(isOn: isSelected)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground), in: shape)
            .overlay {
                shape.strokeBorder(isSelected ? Color.primary : Color.primary.opacity(0.1),
                                   lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(shape)
            .animation(Motion.feedback, value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct Radio: View {
    let isOn: Bool

    var body: some View {
        ZStack {
            if isOn {
                Circle().fill(Color.primary)
                Circle().fill(Color(.systemBackground)).frame(width: 8, height: 8)
            } else {
                Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 1.5)
            }
        }
        .frame(width: 26, height: 26)
        .accessibilityHidden(true)
    }
}

/// "Current weight" over a big "170 lb".
struct SetupReadout: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 44, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(Motion.feedback, value: value)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// A ruler you drag sideways to pick a whole number. Long ticks every 10.
struct RulerPicker: View {
    @Binding var value: Double
    let range: ClosedRange<Int>
    let accessibilityLabel: String
    let accessibilityUnit: String

    @State private var position: Int?

    private let spacing: CGFloat = 10

    init(value: Binding<Double>, range: ClosedRange<Int>, accessibilityLabel: String, accessibilityUnit: String) {
        _value = value
        self.range = range
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityUnit = accessibilityUnit
        _position = State(initialValue: min(max(Int(value.wrappedValue.rounded()), range.lowerBound), range.upperBound))
    }

    var body: some View {
        GeometryReader { geo in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(Array(range), id: \.self) { tick in
                        let major = tick % 10 == 0
                        Rectangle()
                            .fill(major ? Color.primary.opacity(0.8) : Color.secondary.opacity(0.6))
                            .frame(width: major ? 1.5 : 1, height: major ? 56 : 36)
                            .frame(width: spacing, height: 80, alignment: .bottom)
                            .id(tick)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, (geo.size.width - spacing) / 2, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $position, anchor: .center)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.primary)
                    .frame(width: 3, height: 80)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: 80)
        .onChange(of: position) { _, new in
            if let new { value = Double(new) }
        }
        .sensoryFeedback(.selection, trigger: position)
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue("\(Int(value)) \(accessibilityUnit)")
        .accessibilityAdjustableAction { direction in
            let step = direction == .increment ? 1 : -1
            position = min(max(Int(value) + step, range.lowerBound), range.upperBound)
        }
    }
}
