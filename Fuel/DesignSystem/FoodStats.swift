import SwiftUI

/// The four food numbers, each with one icon and one color used everywhere in the app.
enum Macro: CaseIterable {
    case calories, protein, carbs, fat

    var title: String {
        switch self {
        case .calories: "Calories"
        case .protein: "Protein"
        case .carbs: "Carbs"
        case .fat: "Fat"
        }
    }

    var icon: String {
        switch self {
        case .calories: "flame.fill"
        case .protein: "dumbbell.fill"
        case .carbs: "leaf.fill"
        case .fat: "drop.fill"
        }
    }

    var tint: Color {
        switch self {
        case .calories: .primary
        case .protein: .accentColor
        case .carbs: Brand.gold
        case .fat: Brand.fatBlue
        }
    }

    /// "" for calories, " g" for the rest.
    var unit: String { self == .calories ? "" : " g" }

    /// What VoiceOver says after the number.
    var spokenUnit: String { self == .calories ? "calories" : "grams" }

    func value(in macros: Macros) -> Double {
        switch self {
        case .calories: macros.calories
        case .protein: macros.protein
        case .carbs: macros.carbs
        case .fat: macros.fat
        }
    }

    func value(in aims: MacroAims) -> Double {
        switch self {
        case .calories: aims.calories
        case .protein: aims.protein
        case .carbs: aims.carbs
        case .fat: aims.fat
        }
    }

    func value(in meal: Meal) -> Double {
        switch self {
        case .calories: meal.calories
        case .protein: meal.protein
        case .carbs: meal.carbs
        case .fat: meal.fat
        }
    }

    func text(_ value: Double) -> String { Format.wholeNumber(value) + unit }
}

extension Brand {
    /// A quiet blue for fat. Only in food stats.
    static let fatBlue = Color(red: 0.36, green: 0.55, blue: 0.78)
}

// MARK: - Card surface

private struct StatCardSurface: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if colorScheme == .dark {
            content.background(Color(.secondarySystemBackground), in: shape)
        } else {
            content
                .background(Color(.systemBackground), in: shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
        }
    }
}

extension View {
    /// A white card with a hairline and a soft shadow; a raised gray card in dark mode.
    func statCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(StatCardSurface(cornerRadius: cornerRadius))
    }
}

// MARK: - Pieces

/// An icon on a soft circle of its own color.
struct IconCircle: View {
    let icon: String
    let tint: Color
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.4, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14), in: .circle)
            .accessibilityHidden(true)
    }
}

/// An icon circle, a label and a number. Put `.statCard()` on it, or on the group it sits in.
/// Vertical puts the icon on top, for three cards in a row.
struct StatCard: View {
    let icon: String
    let tint: Color
    let label: String
    let value: String
    var vertical = false
    var inset: CGFloat = 12

    var body: some View {
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            IconCircle(icon: icon, tint: tint, size: vertical ? 36 : 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title3.weight(.medium).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(label)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if !vertical { Spacer(minLength: 0) }
        }
        .padding(inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// A ring that fills toward the aim, with the macro's icon in the middle.
struct MacroRing: View {
    let macro: Macro
    let progress: Double
    let size: CGFloat

    var body: some View {
        let line = size * 0.08
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: line)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(macro.tint, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            IconCircle(icon: macro.icon, tint: macro.tint, size: size * 0.48)
        }
        .padding(line / 2)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// A number with a ring, wide for calories and small for the rest: "1,790 / Calories left".
struct RingCard: View {
    let macro: Macro
    let value: Double
    let progress: Double
    let caption: String
    let detail: String?
    let wide: Bool

    init(macro: Macro, value: Double, progress: Double, caption: String, detail: String? = nil, wide: Bool) {
        self.macro = macro
        self.value = value
        self.progress = progress
        self.caption = caption
        self.detail = detail
        self.wide = wide
    }

    /// Planned against the daily aim, as on the Plan tab.
    init(macro: Macro, value: Double, aim: Double, wide: Bool) {
        self.init(macro: macro, value: value, progress: MacroAims.progress(value, of: aim),
                  caption: wide ? "\(macro.title) planned" : macro.title,
                  detail: wide ? "of \(Format.wholeNumber(aim)) a day" : "of \(macro.text(aim))",
                  wide: wide)
    }

    var body: some View {
        Group {
            if wide {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Format.wholeNumber(value))
                            .font(.system(size: 44, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText(value: value))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(caption)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let detail {
                            Text(detail)
                                .font(.footnote.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                    MacroRing(macro: macro, progress: progress, size: 104)
                }
                .padding(24)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text(macro.text(value))
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .contentTransition(.numericText(value: value))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(caption)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    if let detail {
                        Text(detail)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    MacroRing(macro: macro, progress: progress, size: 68)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 12)
                }
                .padding(16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .statCard(cornerRadius: wide ? 24 : 20)
        .animation(Motion.enter, value: progress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
        .accessibilityValue([Format.wholeNumber(value) + " " + macro.spokenUnit, detail].compactMap { $0 }.joined(separator: ", "))
    }
}

/// Protein, carbs and fat of a meal, each with its small icon.
struct MacroLine: View {
    let meal: Meal
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            ForEach([Macro.protein, .carbs, .fat], id: \.self) { macro in
                HStack(spacing: 4) {
                    Image(systemName: macro.icon)
                        .font(.caption2)
                        .foregroundStyle(macro.tint)
                    Text(macro.text(macro.value(in: meal)))
                        .monospacedDigit()
                }
                .fixedSize()
            }
        }
        .font(.footnote)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([Macro.protein, .carbs, .fat]
            .map { "\(Format.wholeNumber($0.value(in: meal))) grams \($0.title.lowercased())" }
            .joined(separator: ", "))
    }
}

/// A meal's calories with the flame.
struct CalorieLabel: View {
    let calories: Double

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: Macro.calories.icon)
                .font(.footnote)
            Text("\(Format.wholeNumber(calories)) calories")
                .monospacedDigit()
        }
        .font(.subheadline.weight(.medium))
    }
}

#Preview("Rings") {
    let aims = MacroAims(goals: PlanGoals())
    let day = Macros(calories: 2446, protein: 167, carbs: 240, fat: 70)
    ScrollView {
        VStack(spacing: 12) {
            RingCard(macro: .calories, value: day.calories, aim: aims.calories, wide: true)
            HStack(spacing: 12) {
                ForEach([Macro.protein, .carbs, .fat], id: \.self) { macro in
                    RingCard(macro: macro, value: macro.value(in: day), aim: macro.value(in: aims), wide: false)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                ForEach(Macro.allCases, id: \.self) { macro in
                    StatCard(icon: macro.icon, tint: macro.tint, label: macro.title, value: macro.text(macro.value(in: day)))
                        .statCard(cornerRadius: 16)
                }
            }
        }
        .padding(20)
    }
}
