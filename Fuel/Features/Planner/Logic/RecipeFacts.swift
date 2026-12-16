import Foundation

/// The short lines on a recipe page.
nonisolated enum RecipeFacts {
    /// "15 min · 1 serving · $1.73 at your prices"
    static func line(minutes: Int, cost: Double, customPrices: Bool) -> String {
        let whose = customPrices ? "your prices" : "typical NRV prices"
        return "\(minutes) min · 1 serving · \(Format.money(cost)) at \(whose)"
    }

    /// "35 g protein per $1", or `nil` when the meal costs next to nothing.
    static func proteinPerDollar(protein: Double, cost: Double) -> String? {
        guard cost >= 0.01 else { return nil }
        return "\(Format.wholeNumber(protein / cost)) g protein per $1"
    }

    /// "3:00", "1:06". Rounds up so the clock never shows 0:00 before the end.
    static func clock(_ seconds: TimeInterval) -> String {
        let whole = max(0, Int(seconds.rounded(.up)))
        return "\(whole / 60):" + String(format: "%02d", whole % 60)
    }
}

/// A countdown for one recipe step. Keeps only when it started, so it stays right if the screen sleeps.
nonisolated struct CookingTimer: Hashable, Sendable {
    let minutes: Int
    let startedAt: Date

    var duration: TimeInterval { TimeInterval(minutes * 60) }

    func remaining(at now: Date) -> TimeInterval {
        max(0, duration - now.timeIntervalSince(startedAt))
    }

    func isFinished(at now: Date) -> Bool {
        remaining(at: now) <= 0
    }
}
