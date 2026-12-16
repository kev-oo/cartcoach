import Foundation
import SwiftData
import Testing
@testable import Fuel

@MainActor
struct PlannerStoreTests {
    private let container = try! ModelContainer(
        for: PantryItem.self, SavedPlan.self, PriceOverride.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    @Test func planRoundTrips() throws {
        let result = MealPlanner().make(budget: 60, goals: PlanGoals(), prices: PriceBook(), seed: 9)
        container.mainContext.insert(SavedPlan(plan: result.plan, budget: 60, seed: 9))
        try container.mainContext.save()

        let saved = try #require(try container.mainContext.fetch(FetchDescriptor<SavedPlan>()).first)
        #expect(saved.plan == result.plan)
        #expect(saved.budget == 60)
        #expect(saved.seed == 9)
        #expect(saved.checked.isEmpty)
    }

    @Test func unknownMealDropsPlan() {
        let old = samplePlan(change: (4, .dinner, "retired-meal"))
        let saved = SavedPlan(plan: old, budget: 50, seed: 1)
        #expect(saved.plan == nil)

        let garbage = SavedPlan(plan: samplePlan(), budget: 50, seed: 1)
        garbage.planData = Data("not a plan".utf8)
        #expect(garbage.plan == nil)
    }

    @Test func overridesBuildPriceBook() throws {
        let eggs = try #require(MealCatalog.ingredient("eggs"))
        let rice = try #require(MealCatalog.ingredient("rice"))
        let milk = try #require(MealCatalog.ingredient("milk"))
        let book = PriceBook([PriceOverride(ingredientID: "eggs", price: 2.50),
                              PriceOverride(ingredientID: "rice", price: 1.99)])
        #expect(book.packagePrice(eggs) == 2.50)
        #expect(book.packagePrice(rice) == 1.99)
        #expect(book.packagePrice(milk) == milk.typicalPrice)
    }

    @Test func savingReplacesOldPlan() throws {
        let context = container.mainContext
        SavedPlan.save(samplePlan(), budget: 50, seed: 1, in: context)
        SavedPlan.save(samplePlan(breakfast: "overnight-oats"), budget: 55, seed: 2, in: context)

        let all = try context.fetch(FetchDescriptor<SavedPlan>())
        #expect(all.count == 1)
        #expect(all.first?.budget == 55)
    }
}
