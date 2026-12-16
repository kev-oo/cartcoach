import SwiftUI

/// The summary before the first week is built. Blocks when a meal time has no meals left.
struct SetupDoneStep: View {
    let goals: PlanGoals
    let budget: Double
    let store: String?
    @Binding var deck: FoodDeckState

    var body: some View {
        let prefs = deck.prefs
        VStack(alignment: .leading, spacing: 32) {
            SetupHeading(title: "Your week is ready to build", detail: "Change any of this later in Settings.")
            VStack(alignment: .leading, spacing: 16) {
                Text("What we aim for each week")
                    .font(.body.weight(.medium))
                row("\(Format.wholeNumber(goals.proteinPerDay)) g protein a day")
                row("About \(Format.wholeNumber((goals.caloriesLow + goals.caloriesHigh) / 2)) calories a day")
                row("Under \(PlanText.dollars(budget)) of groceries")
                row(prefs.disliked.isEmpty ? "Meals from all 20 foods" : "Nothing with the foods you skip")
                row("A shopping list\(store.map { " for \($0)" } ?? "")")
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground), in: .rect(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.primary.opacity(0.1))
            }
            ForEach(MealSlot.allCases, id: \.self) { slot in
                if let note = SetupText.slotNote(slot, foods: prefs) { noteView(note, slot: slot) }
            }
        }
    }

    private func row(_ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark")
                .font(.caption.weight(.bold))
                .foregroundStyle(Color(.systemBackground))
                .frame(width: 24, height: 24)
                .background(Color.primary, in: .circle)
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func noteView(_ note: SlotNote, slot: MealSlot) -> some View {
        switch note {
        case .empty(let text):
            VStack(alignment: .leading, spacing: 12) {
                Text(text)
                    .font(.body.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                FlowChips(items: SetupText.blockers(slot, foods: deck.prefs)) { ingredient in
                    withAnimation(Motion.feedback) { deck.setChoice(nil, for: ingredient.id) }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20, style: .continuous))
        case .thin(let text):
            Label(text, systemImage: "info.circle")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

/// "Keep eggs", "Keep oats" … as pills that wrap.
private struct FlowChips: View {
    let items: [Ingredient]
    let onTap: (Ingredient) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chips }
            VStack(alignment: .leading, spacing: 8) { chips }
        }
    }

    private var chips: some View {
        ForEach(items, id: \.id) { ingredient in
            Button("Keep \(SetupText.shortName(ingredient))") { onTap(ingredient) }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .padding(.horizontal, 16)
                .frame(height: 36)
                .background(Color(.systemBackground), in: .capsule)
                .overlay { Capsule().strokeBorder(Color.primary.opacity(0.15)) }
                .buttonStyle(.plain)
        }
    }
}

/// While the first week is planned: a count up to 100%, and what's happening, ticked off as it goes.
struct BuildingStep: View {
    let goals: PlanGoals
    let budget: Double
    let work: @MainActor () async -> Void
    let onDone: () -> Void

    @State private var progress = 0.0

    private var lines: [String] {
        ["Picking meals you like",
         "Fitting your \(PlanText.dollars(budget)) budget",
         "Aiming for \(Format.wholeNumber(goals.proteinPerDay)) g protein a day",
         "Making your shopping list"]
    }

    private func isDone(_ index: Int) -> Bool { progress >= Double(index + 1) / Double(lines.count) - 0.02 }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("\(Int((progress * 100).rounded()))%")
                .font(.system(size: 64, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
            Text("We're building your week")
                .font(.system(size: 28, weight: .semibold))
                .multilineTextAlignment(.center)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemGray5))
                    Capsule().fill(Color.accentColor).frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 8)
            Text(lines.indices.first { !isDone($0) }.map { lines[$0] } ?? "Done")
                .foregroundStyle(.secondary)
                .contentTransition(.opacity)
            VStack(alignment: .leading, spacing: 16) {
                Text("Your first week")
                    .font(.body.weight(.medium))
                ForEach(lines.indices, id: \.self) { index in
                    HStack {
                        Text(lines[index])
                        Spacer()
                        Image(systemName: "checkmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color(.systemBackground))
                            .frame(width: 24, height: 24)
                            .background(Color.primary, in: .circle)
                            .opacity(isDone(index) ? 1 : 0)
                            .scaleEffect(isDone(index) ? 1 : 0.6)
                            .animation(Motion.feedback, value: isDone(index))
                            .accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(isDone(index) ? "Done" : "")
                }
            }
            .padding(24)
            .background(Color(.systemBackground), in: .rect(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.primary.opacity(0.1))
            }
            .padding(.top, 16)
            Spacer()
        }
        .padding(.horizontal, 20)
        .task {
            let planning = Task { await work() }
            for step in 1...50 {
                try? await Task.sleep(for: .milliseconds(44))
                withAnimation(.linear(duration: 0.044)) { progress = Double(step) / 50 }
            }
            await planning.value
            try? await Task.sleep(for: .milliseconds(400))
            onDone()
        }
    }
}
