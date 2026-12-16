import SwiftUI

/// Full-screen cooking: one step at a time in large text, with timers that keep running between steps.
struct CookingView: View {
    let mealName: String
    let recipe: Recipe

    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var timers: [Int: CookingTimer] = [:]
    @State private var finished: Set<Int> = []
    @State private var now = Date.now

    private var step: RecipeStep { recipe.steps[index] }
    private var isLast: Bool { index == recipe.steps.count - 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            topBar
            ProgressView(value: Double(index + 1), total: Double(recipe.steps.count))
                .accessibilityHidden(true)
            otherTimers
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    Text(step.text)
                        .font(.system(size: 30))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id(index)
                        .transition(.opacity)
                    if let minutes = step.timerMinutes {
                        timerControl(minutes)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            HStack(spacing: 12) {
                Button("Back") { move(-1) }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(index == 0)
                Button {
                    if isLast { dismiss() } else { move(1) }
                } label: {
                    Text(isLast ? "Done" : "Next").frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .sensoryFeedback(.success, trigger: finished.count) { old, new in new > old }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task(id: timers) { await tick() }
    }

    // MARK: Parts

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.medium))
                    .frame(width: 36, height: 36)
                    .background(Color(.secondarySystemBackground), in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
            Spacer()
            VStack(spacing: 2) {
                Text("Step \(index + 1) of \(recipe.steps.count)")
                    .font(.subheadline.weight(.medium).monospacedDigit())
                Text(mealName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Color.clear.frame(width: 36, height: 36)
        }
    }

    /// Timers still going on other steps; tapping one goes back to its step.
    @ViewBuilder
    private var otherTimers: some View {
        let others = timers.keys.sorted().filter { $0 != index }
        if !others.isEmpty {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(others, id: \.self) { stepIndex in
                        if let timer = timers[stepIndex] {
                            Button {
                                withAnimation(Motion.feedback) { index = stepIndex }
                            } label: {
                                Label("Step \(stepIndex + 1) · " + (timer.isFinished(at: now) ? "Done" : RecipeFacts.clock(timer.remaining(at: now))),
                                      systemImage: "timer")
                                    .font(.subheadline.monospacedDigit())
                            }
                            .buttonStyle(QuietButtonStyle())
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    @ViewBuilder
    private func timerControl(_ minutes: Int) -> some View {
        if let timer = timers[index] {
            VStack(alignment: .leading, spacing: 12) {
                if timer.isFinished(at: now) {
                    Label("Time's up", systemImage: "checkmark")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                } else {
                    Text(RecipeFacts.clock(timer.remaining(at: now)))
                        .font(.system(size: 56, weight: .medium).monospacedDigit())
                        .contentTransition(.numericText(countsDown: true))
                        .accessibilityLabel("\(Int(timer.remaining(at: now) / 60) + 1) minutes left")
                }
                Button(timer.isFinished(at: now) ? "Clear timer" : "Cancel timer") {
                    timers[index] = nil
                    finished.remove(index)
                }
                .buttonStyle(QuietButtonStyle())
            }
        } else {
            Button {
                now = .now
                timers[index] = CookingTimer(minutes: minutes, startedAt: now)
            } label: {
                Label("Start \(minutes) min timer", systemImage: "timer")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    // MARK: Actions

    private func move(_ by: Int) {
        withAnimation(Motion.feedback) {
            index = min(max(index + by, 0), recipe.steps.count - 1)
        }
    }

    /// Updates the clock every second while a timer runs, and buzzes once when one ends.
    private func tick() async {
        while !Task.isCancelled, timers.contains(where: { !finished.contains($0.key) }) {
            now = .now
            for (stepIndex, timer) in timers where timer.isFinished(at: now) && !finished.contains(stepIndex) {
                finished.insert(stepIndex)
            }
            try? await Task.sleep(for: .seconds(1))
        }
        now = .now
    }
}
