import SwiftData
import SwiftUI

/// One planned meal: its photo, cost, macros, ingredients and steps, with Swap and Start cooking.
struct RecipeScreen: View {
    let saved: SavedPlan
    let target: SwapTarget
    let prices: PriceBook
    let goals: PlanGoals

    private enum Section: String, CaseIterable { case ingredients = "Ingredients", steps = "Steps" }

    @State private var section = Section.ingredients
    @State private var swapping = false
    @State private var cooking = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var plan: WeekPlan? { saved.plan }
    private var meal: Meal? { plan?.meal(day: target.day, slot: target.slot) }

    var body: some View {
        Group {
            if let plan, let meal {
                content(meal, plan: plan)
            } else {
                ContentUnavailableView("No meal here", systemImage: "fork.knife")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ meal: Meal, plan: WeekPlan) -> some View {
        let recipe = meal.recipe
        let cost = meal.cost(with: prices)
        let custom = meal.parts.contains { part in
            MealCatalog.ingredient(part.ingredientID).map(prices.isCustom) ?? false
        }
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                photo(meal)
                if let credit = recipe?.photoCredit {
                    Text(credit)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                }
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(PlanText.dayNames[target.day]) · \(target.slot.title)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(meal.name)
                            .font(.system(size: 28, weight: .medium))
                            .fixedSize(horizontal: false, vertical: true)
                        Text(RecipeFacts.line(minutes: recipe?.minutes ?? 0, cost: cost, customPrices: custom))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        macros(meal)
                        if let perDollar = RecipeFacts.proteinPerDollar(protein: meal.protein, cost: cost) {
                            Text(perDollar)
                                .font(.footnote.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Picker("Show", selection: $section) {
                        ForEach(Section.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    switch section {
                    case .ingredients: ingredients(meal)
                    case .steps: steps(recipe)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
        }
        .hardTopEdge()
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 12) {
                Button("Swap") { swapping = true }
                    .buttonStyle(SecondaryButtonStyle())
                Button {
                    cooking = true
                } label: {
                    Text("Start cooking").frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(recipe == nil)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.bar)
        }
        .sheet(isPresented: $swapping) {
            SwapSheet(saved: saved, plan: plan, target: target, prices: prices, goals: goals)
        }
        .fullScreenCover(isPresented: $cooking) {
            if let recipe { CookingView(mealName: meal.name, recipe: recipe) }
        }
    }

    // MARK: Parts

    private func photo(_ meal: Meal) -> some View {
        Color(.secondarySystemBackground)
            .frame(height: 240)
            .overlay {
                if UIImage(named: meal.photoName) != nil {
                    Image(meal.photoName)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "fork.knife")
                        .font(.largeTitle)
                        .foregroundStyle(.tertiary)
                }
            }
            .clipShape(.rect(cornerRadius: 20, style: .continuous))
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .accessibilityHidden(true)
    }

    private func macros(_ meal: Meal) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: typeSize.isAccessibilitySize ? 2 : 4)
        return LazyVGrid(columns: columns, spacing: 8) {
            tile(Format.wholeNumber(meal.calories), "Calories", lead: false)
            tile(Format.wholeNumber(meal.protein) + " g", "Protein", lead: true)
            tile(Format.wholeNumber(meal.carbs) + " g", "Carbs", lead: false)
            tile(Format.wholeNumber(meal.fat) + " g", "Fat", lead: false)
        }
    }

    private func tile(_ value: String, _ label: String, lead: Bool) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.weight(.medium).monospacedDigit())
                .foregroundStyle(lead ? Color.accentColor : Color.primary)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func ingredients(_ meal: Meal) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(meal.parts.enumerated()), id: \.offset) { position, part in
                if let ingredient = MealCatalog.ingredient(part.ingredientID) {
                    if position > 0 { Divider() }
                    HStack(spacing: 12) {
                        Text(ingredient.describe(part.amount))
                        Spacer(minLength: 8)
                        if saved.checked.contains(ingredient.id) {
                            Label("Bought", systemImage: "checkmark")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    @ViewBuilder
    private func steps(_ recipe: Recipe?) -> some View {
        if let recipe {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.body.weight(.medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 20, alignment: .leading)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(step.text)
                                .fixedSize(horizontal: false, vertical: true)
                            if let minutes = step.timerMinutes {
                                Label("\(minutes) min timer", systemImage: "timer")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        } else {
            Text("No steps for this meal yet")
                .foregroundStyle(.secondary)
        }
    }
}

private extension View {
    /// Text scrolling under the back button fades out instead of showing through it.
    @ViewBuilder
    func hardTopEdge() -> some View {
        if #available(iOS 26, *) {
            scrollEdgeEffectStyle(.hard, for: .top)
        } else {
            self
        }
    }
}
