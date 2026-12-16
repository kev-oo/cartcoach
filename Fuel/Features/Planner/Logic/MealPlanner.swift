import Foundation

/// A small, fast random number generator that gives the same numbers for the same seed (SplitMix64),
/// so a plan can be reproduced in tests.
nonisolated struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// A planned week and how it adds up.
nonisolated struct PlanResult: Equatable, Sendable {
    let plan: WeekPlan
    let totals: PlanTotals
    /// `nil` when this plan meets the protein goal. Otherwise the lowest whole-dollar budget that does,
    /// or, when no budget can (see `goalReachable`), what the most protein the meals can give costs.
    let budgetForGoal: Double?
    /// `false` when the built-in meals can't reach the protein goal at any price.
    let goalReachable: Bool
}

/// Builds weeks of meals that fit a budget and hit a protein goal.
///
/// It fills thousands of random weeks, keeps the best few, and improves each by swapping one meal at a
/// time while that helps. "Best" is a score where staying in budget matters most, then protein, then
/// calories, then variety, then spending less.
nonisolated struct MealPlanner: Sendable {
    var tries = 3000
    /// The best random weeks that get improved one swap at a time.
    var polished = 6

    static let maxRepeats = 3

    func make(budget: Double, goals: PlanGoals, prices: PriceBook, foods: FoodPrefs = FoodPrefs(),
              seed: UInt64) -> PlanResult {
        let model = Model(prices: prices, goals: goals, foods: foods)
        var random = SeededGenerator(seed: seed)
        let planning = Weights.planning(budget: budget)
        var week = search(model, weights: planning, random: &random)
        if model.listTotal(week) > budget {
            // Over budget: start again from the cheapest week there is and improve it within the budget.
            let cheap = model.improve(search(model, weights: .cheapest, random: &random), planning)
            if model.score(cheap, planning) < model.score(week, planning) { week = cheap }
        }
        let best = model.plan(from: week)
        let totals = ShoppingList.totals(for: best, prices: prices)

        guard Self.shortfall(totals, goals: goals) > 0.001 else {
            return PlanResult(plan: best, totals: totals, budgetForGoal: nil, goalReachable: true)
        }
        // Too little money (or too big a goal): find the cheapest week that reaches the goal.
        let cheapest = model.plan(from: search(model, weights: .cheapestForGoal, random: &random))
        let cheapestTotals = ShoppingList.totals(for: cheapest, prices: prices)
        return PlanResult(
            plan: best,
            totals: totals,
            budgetForGoal: cheapestTotals.listTotal.rounded(.up),
            goalReachable: Self.shortfall(cheapestTotals, goals: goals) <= 0.001
        )
    }

    /// Up to three other meals for one slot that keep the list within budget and under the repeat limit,
    /// closest in cost to the current meal first.
    func alternatives(day: Int, slot: MealSlot, in plan: WeekPlan,
                      budget: Double, goals: PlanGoals, prices: PriceBook,
                      foods: FoodPrefs = FoodPrefs()) -> [Meal] {
        guard let current = plan.meal(day: day, slot: slot) else { return [] }
        let currentCost = current.cost(with: prices)
        let counts = plan.mealCounts
        return MealCatalog.meals(for: slot)
            .filter { $0.id != current.id && counts[$0.id, default: 0] < Self.maxRepeats && foods.allows($0) }
            .filter { meal in
                var swapped = plan
                swapped.set(meal.id, day: day, slot: slot)
                return ShoppingList.totals(for: swapped, prices: prices).listTotal <= budget + 0.0001
            }
            .sorted { abs($0.cost(with: prices) - currentCost) < abs($1.cost(with: prices) - currentCost) }
            .prefix(3)
            .map { $0 }
    }

    static func shortfall(_ totals: PlanTotals, goals: PlanGoals) -> Double {
        max(0, goals.proteinPerDay - totals.proteinPerDay) + max(0, 0.8 * goals.proteinPerDay - totals.lowestDayProtein)
    }

    // MARK: Search

    private func search(_ model: Model, weights: Weights, random: inout SeededGenerator) -> [Int] {
        var candidates: [(score: Double, week: [Int])] = []
        for _ in 0..<max(tries, 1) {
            let week = model.randomWeek(using: &random)
            let score = model.score(week, weights)
            if candidates.count < polished {
                candidates.append((score, week))
                candidates.sort { $0.score < $1.score }
            } else if score < candidates[candidates.count - 1].score {
                candidates[candidates.count - 1] = (score, week)
                candidates.sort { $0.score < $1.score }
            }
        }
        let improved = candidates.map { model.improve($0.week, weights) }
        return improved.min { model.score($0, weights) < model.score($1, weights) }!
    }

    /// How much each part of the score counts.
    private struct Weights {
        var budget: Double
        var over: Double
        var shortfall: Double
        var calories: Double
        var repeats: Double
        var spend: Double
        /// Taken off the score for each planned meal with a liked food, so likes only break near-ties.
        var likes: Double = 0

        static func planning(budget: Double) -> Weights {
            Weights(budget: budget, over: 100_000, shortfall: 50, calories: 0.05, repeats: 0.5, spend: 0.1, likes: 0.01)
        }

        /// For "how much money reaches the goal": no budget, protein first, then the lowest total.
        static let cheapestForGoal = Weights(budget: .infinity, over: 0, shortfall: 1000, calories: 0.001, repeats: 0.01, spend: 1)

        /// The lowest total, whatever the protein.
        static let cheapest = Weights(budget: .infinity, over: 0, shortfall: 0.001, calories: 0, repeats: 0.001, spend: 1)
    }

    /// The catalog flattened into arrays, so scoring thousands of weeks stays fast.
    private struct Model {
        let meals: [Meal]
        let protein: [Double]
        let calories: [Double]
        /// Per meal: (ingredient index, amount).
        let parts: [[(Int, Double)]]
        let unitsPerPackage: [Double]
        let packagePrice: [Double]
        /// Meal indices allowed in each slot, in `MealSlot.allCases` order. Meals with a disliked food are left
        /// out, unless that would leave the slot empty.
        let slotMeals: [[Int]]
        /// Per meal: whether it has a liked food.
        let liked: [Bool]
        let goals: PlanGoals

        init(prices: PriceBook, goals: PlanGoals, foods: FoodPrefs) {
            let ingredients = MealCatalog.ingredients
            let ingredientIndex = Dictionary(uniqueKeysWithValues: ingredients.enumerated().map { ($1.id, $0) })
            let allMeals = MealCatalog.meals
            meals = allMeals
            protein = allMeals.map(\.protein)
            calories = allMeals.map(\.calories)
            parts = allMeals.map { meal in
                meal.parts.compactMap { part in ingredientIndex[part.ingredientID].map { ($0, part.amount) } }
            }
            unitsPerPackage = ingredients.map(\.unitsPerPackage)
            packagePrice = ingredients.map(prices.packagePrice)
            slotMeals = MealSlot.allCases.map { slot in
                let all = allMeals.indices.filter { allMeals[$0].slots.contains(slot) }
                let allowed = all.filter { foods.allows(allMeals[$0]) }
                return allowed.isEmpty ? all : allowed
            }
            liked = allMeals.map(foods.likes)
            self.goals = goals
        }

        var slotCount: Int { MealSlot.allCases.count }

        /// A week as 28 meal indices, day by day. Each meal fits its slot and appears at most 3 times.
        ///
        /// Half the weeks draw each slot from a small random menu of 3 meals. Packages round up, so weeks
        /// that reuse a few ingredients are much cheaper, and one-swap improvements rarely find them alone.
        func randomWeek(using random: inout SeededGenerator) -> [Int] {
            var counts = [Int](repeating: 0, count: meals.count)
            var week = [Int]()
            week.reserveCapacity(WeekPlan.dayCount * slotCount)
            let menus: [[Int]]? = Bool.random(using: &random)
                ? slotMeals.map { Array($0.shuffled(using: &random).prefix(3)) }
                : nil
            for _ in 0..<WeekPlan.dayCount {
                for slot in 0..<slotCount {
                    let open = slotMeals[slot].filter { counts[$0] < MealPlanner.maxRepeats }
                    let onMenu = menus?[slot].filter { counts[$0] < MealPlanner.maxRepeats } ?? []
                    let choices = !onMenu.isEmpty ? onMenu : (open.isEmpty ? slotMeals[slot] : open)
                    let pick = choices.randomElement(using: &random)!
                    counts[pick] += 1
                    week.append(pick)
                }
            }
            return week
        }

        /// Swaps one meal at a time for whichever lowers the score most, until no swap helps.
        func improve(_ start: [Int], _ weights: Weights) -> [Int] {
            var week = start
            var best = score(week, weights)
            for _ in 0..<8 {
                var changed = false
                for position in week.indices {
                    let slot = position % slotCount
                    var kept = week[position]
                    for candidate in slotMeals[slot] where candidate != kept {
                        week[position] = candidate
                        if count(of: candidate, in: week) <= MealPlanner.maxRepeats {
                            let candidateScore = score(week, weights)
                            if candidateScore < best - 1e-9 {
                                best = candidateScore
                                kept = candidate
                                changed = true
                                continue
                            }
                        }
                        week[position] = kept
                    }
                }
                if !changed { break }
            }
            return week
        }

        func listTotal(_ week: [Int]) -> Double {
            var amounts = [Double](repeating: 0, count: unitsPerPackage.count)
            for meal in week { for (ingredient, amount) in parts[meal] { amounts[ingredient] += amount } }
            return amounts.indices.reduce(0) { total, index in
                amounts[index] > 0 ? total + (amounts[index] / unitsPerPackage[index] - 1e-9).rounded(.up) * packagePrice[index] : total
            }
        }

        func score(_ week: [Int], _ weights: Weights) -> Double {
            var amounts = [Double](repeating: 0, count: unitsPerPackage.count)
            var counts = [Int](repeating: 0, count: meals.count)
            var totalProtein = 0.0, totalCalories = 0.0, lowestDay = Double.infinity
            for day in 0..<WeekPlan.dayCount {
                var dayProtein = 0.0
                for slot in 0..<slotCount {
                    let meal = week[day * slotCount + slot]
                    counts[meal] += 1
                    dayProtein += protein[meal]
                    totalCalories += calories[meal]
                    for (ingredient, amount) in parts[meal] { amounts[ingredient] += amount }
                }
                totalProtein += dayProtein
                lowestDay = min(lowestDay, dayProtein)
            }
            var likedCount = 0
            for meal in week where liked[meal] { likedCount += 1 }
            var listTotal = 0.0
            for index in amounts.indices where amounts[index] > 0 {
                listTotal += (amounts[index] / unitsPerPackage[index] - 1e-9).rounded(.up) * packagePrice[index]
            }
            let days = Double(WeekPlan.dayCount)
            let proteinPerDay = totalProtein / days
            let caloriesPerDay = totalCalories / days
            let shortfall = max(0, goals.proteinPerDay - proteinPerDay) + max(0, 0.8 * goals.proteinPerDay - lowestDay)
            let caloriesOff = max(0, goals.caloriesLow - caloriesPerDay) + max(0, caloriesPerDay - goals.caloriesHigh)
            let repeats = counts.reduce(0) { $0 + max(0, $1 - 1) }
            let over = weights.budget.isFinite ? max(0, listTotal - weights.budget) : 0
            return weights.over * over + weights.shortfall * shortfall + weights.calories * caloriesOff
                + weights.repeats * Double(repeats) + weights.spend * listTotal - weights.likes * Double(likedCount)
        }

        func plan(from week: [Int]) -> WeekPlan {
            WeekPlan(days: (0..<WeekPlan.dayCount).map { day in
                (0..<slotCount).map { meals[week[day * slotCount + $0]].id }
            })
        }

        private func count(of meal: Int, in week: [Int]) -> Int {
            week.reduce(0) { $0 + ($1 == meal ? 1 : 0) }
        }
    }
}
