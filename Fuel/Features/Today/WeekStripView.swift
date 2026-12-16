import SwiftUI

/// Monday to Sunday as day circles. The picked day sits on a white card.
/// Without `progress` (the plan), every day looks alike.
/// With `progress`, a day's circle fills by how much of the calorie aim was eaten; days with nothing are dashed.
struct WeekStripView: View {
    let days: [Date]
    @Binding var selected: Date
    let today: Date
    var progress: ((Date) -> Double?)? = nil

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days, id: \.self) { day in
                Button {
                    withAnimation(Motion.feedback) { selected = day }
                } label: {
                    DayCell(day: day, isSelected: day == selected, isToday: day == today,
                            isFuture: day > today, fill: progress?(day), tracks: progress != nil)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

private struct DayCell: View {
    let day: Date
    let isSelected: Bool
    let isToday: Bool
    let isFuture: Bool
    let fill: Double?
    let tracks: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 8) {
            Text(day.formatted(.dateTime.weekday(.abbreviated)))
                .font(.footnote.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? .primary : .secondary)
            ZStack {
                if let fill, fill > 0 {
                    Circle().stroke(Color.primary.opacity(0.1), lineWidth: 2.5)
                    Circle()
                        .trim(from: 0, to: min(fill, 1))
                        .stroke(Color.primary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                } else if tracks && !isFuture {
                    Circle().stroke(Color.primary.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
                } else {
                    Circle().stroke(Color.primary.opacity(isSelected ? 0.6 : 0.12), lineWidth: isSelected ? 2 : 1.5)
                }
                Text(day.formatted(.dateTime.day()))
                    .font(.subheadline.weight(isSelected || isToday ? .semibold : .regular).monospacedDigit())
                    .minimumScaleFactor(0.6)
            }
            .frame(width: 38, height: 38)
        }
        .opacity(isFuture && tracks && !isSelected ? 0.45 : 1)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background {
            if isSelected {
                Color.clear.statCard(cornerRadius: 18)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).month().day()) + (isToday ? ", today" : ""))
        .accessibilityValue(fill.map { "\(Format.percent(min($0, 1))) of calories eaten" } ?? "")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
