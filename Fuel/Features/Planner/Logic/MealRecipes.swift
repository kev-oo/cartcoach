import Foundation

/// One step of a recipe. `timerMinutes` is set when the step waits on something.
nonisolated struct RecipeStep: Hashable, Sendable {
    let text: String
    let timerMinutes: Int?
}

/// How to cook a built-in meal, for one serving.
nonisolated struct Recipe: Hashable, Sendable {
    let minutes: Int
    let steps: [RecipeStep]
    /// "Photo: Ben Kolde, Unsplash"
    let photoCredit: String
}

extension Meal {
    var recipe: Recipe? { MealRecipes.recipe(for: id) }
    /// The asset catalog name of the meal's photo.
    var photoName: String { "meal-\(id)" }
}

/// Recipes for the built-in meals. Amounts match each meal's parts. Photos are free Unsplash
/// photos (Unsplash License), listed with their pages in Design/meal-photos.json.
nonisolated enum MealRecipes {
    static func recipe(for mealID: String) -> Recipe? { recipes[mealID] }

    private static let recipes: [String: Recipe] = [
        "eggs-and-toast": Recipe(minutes: 10, steps: [
            step("Toast 2 slices of bread."),
            step("Heat a pan over medium heat with a little oil or butter."),
            step("Crack in 3 eggs and cook until the whites set, about 3 minutes.", timer: 3),
            step("Season with salt and pepper and serve on the toast."),
        ], photoCredit: "Photo: Ben Kolde, Unsplash"),
        "overnight-oats": Recipe(minutes: 5, steps: [
            step("Make this the night before."),
            step("Stir 1 cup oats, 250 g Greek yogurt and half a cup of milk together in a jar."),
            step("Cover and keep it in the fridge overnight, or at least 4 hours."),
            step("Stir and eat it cold. Add a splash of milk if it's too thick."),
        ], photoCredit: "Photo: Jessica Arias, Unsplash"),
        "egg-cheese-burrito": Recipe(minutes: 10, steps: [
            step("Whisk 4 eggs with a pinch of salt."),
            step("Scramble them in a pan over medium heat, stirring, for about 3 minutes.", timer: 3),
            step("Warm the tortilla in a dry pan or the microwave for 20 seconds."),
            step("Fill it with the eggs and 28 g shredded cheese, then roll it up."),
        ], photoCredit: "Photo: Gaby Aziz, Unsplash"),
        "peanut-butter-oatmeal": Recipe(minutes: 10, steps: [
            step("Put 1 cup oats and 1 cup milk in a pot over medium heat."),
            step("Simmer, stirring, until thick, about 5 minutes.", timer: 5),
            step("Stir in 2 tbsp peanut butter."),
            step("Slice the banana on top."),
        ], photoCredit: "Photo: Yente Van Eynde, Unsplash"),
        "cottage-cheese-toast": Recipe(minutes: 5, steps: [
            step("Toast 2 slices of bread."),
            step("Spread 250 g cottage cheese over the toast."),
            step("Slice the banana on top. Add a pinch of cinnamon if you have it."),
        ], photoCredit: "Photo: Monika Grabkowska, Unsplash"),
        "chicken-rice-bowl": Recipe(minutes: 30, steps: [
            step("Rinse ¾ cup rice and simmer it in 1½ cups water, covered, for 18 minutes.", timer: 18),
            step("Season 250 g chicken thighs with salt, pepper and garlic powder."),
            step("Cook the chicken in a pan over medium-high heat, about 6 minutes a side, until no pink is left inside.", timer: 12),
            step("Microwave 1 cup frozen broccoli for 4 minutes.", timer: 4),
            step("Slice the chicken and serve it over the rice with the broccoli."),
        ], photoCredit: "Photo: James Frewin, Unsplash"),
        "tuna-pasta": Recipe(minutes: 15, steps: [
            step("Boil 100 g pasta in salted water for 10 minutes.", timer: 10),
            step("Add 1 cup frozen vegetables to the pot for the last 3 minutes."),
            step("Drain, keeping a splash of the cooking water."),
            step("Stir in 2 drained cans of tuna, the splash of water, salt and pepper."),
        ], photoCredit: "Photo: Nerfee Mirandilla, Unsplash"),
        "bean-cheese-burritos": Recipe(minutes: 10, steps: [
            step("Drain and rinse 1 can black beans."),
            step("Warm the beans in a pan for 3 minutes, mashing some with a fork. Season with salt and cumin.", timer: 3),
            step("Warm 2 tortillas."),
            step("Fill each with half the beans and 20 g shredded cheese, then roll them up."),
        ], photoCredit: "Photo: Max Griss, Unsplash"),
        "turkey-rice-bowl": Recipe(minutes: 25, steps: [
            step("Simmer ¾ cup rice in 1½ cups water, covered, for 18 minutes.", timer: 18),
            step("Brown 227 g ground turkey in a pan over medium-high heat, breaking it up, for about 7 minutes.", timer: 7),
            step("Add 1 cup frozen vegetables and a splash of soy sauce, and cook 3 more minutes.", timer: 3),
            step("Serve it over the rice."),
        ], photoCredit: "Photo: Roman Bonapart, Unsplash"),
        "chicken-wraps": Recipe(minutes: 20, steps: [
            step("Slice 200 g chicken breast into strips and season with salt, pepper and paprika."),
            step("Cook in a pan over medium-high heat until cooked through, about 8 minutes.", timer: 8),
            step("Warm 2 tortillas."),
            step("Fill each with half the chicken and 14 g shredded cheese, then wrap."),
        ], photoCredit: "Photo: Leanna Myers, Unsplash"),
        "tuna-toast": Recipe(minutes: 5, steps: [
            step("Drain 1 can of tuna and mash it with a fork. Add salt, pepper and a little mustard or mayo if you like."),
            step("Toast 2 slices of bread."),
            step("Pile the tuna on the toast."),
        ], photoCredit: "Photo: Dillon Lobo, Unsplash"),
        "turkey-chili": Recipe(minutes: 35, steps: [
            step("Simmer ½ cup rice in 1 cup water, covered, for 18 minutes.", timer: 18),
            step("Brown 227 g ground turkey in a pot for about 7 minutes.", timer: 7),
            step("Add half a can of drained black beans, 1 tsp chili powder, a pinch of cumin and half a cup of water."),
            step("Simmer for 15 minutes, stirring now and then.", timer: 15),
            step("Serve it over the rice."),
        ], photoCredit: "Photo: Svitlana, Unsplash"),
        "lentil-curry": Recipe(minutes: 35, steps: [
            step("Rinse ¾ cup dry lentils."),
            step("Simmer them in 2 cups water with 1 tsp curry powder and a pinch of salt until soft, about 25 minutes.", timer: 25),
            step("Meanwhile, simmer ½ cup rice in 1 cup water, covered, for 18 minutes.", timer: 18),
            step("Stir 1 cup frozen vegetables into the lentils for the last 5 minutes."),
            step("Serve the curry over the rice."),
        ], photoCredit: "Photo: Zoshua Colah, Unsplash"),
        "chicken-pasta": Recipe(minutes: 25, steps: [
            step("Boil 100 g pasta in salted water for 10 minutes.", timer: 10),
            step("Add 1 cup frozen broccoli to the pot for the last 3 minutes, then drain."),
            step("Meanwhile, cut 200 g chicken breast into bites, season, and cook in a pan for about 8 minutes.", timer: 8),
            step("Toss the pasta and broccoli with the chicken, a little oil, salt and pepper."),
        ], photoCredit: "Photo: Nadiia Ganzhyi, Unsplash"),
        "egg-fried-rice": Recipe(minutes: 30, steps: [
            step("Simmer ¾ cup rice in 1½ cups water, covered, for 18 minutes, then spread it out to cool. Leftover rice works best.", timer: 18),
            step("Scramble 4 eggs in an oiled pan for 2 minutes, then set them aside.", timer: 2),
            step("Cook 1 cup frozen vegetables in the pan for 3 minutes.", timer: 3),
            step("Add the rice and fry for 3 minutes, then stir in the eggs and a splash of soy sauce.", timer: 3),
        ], photoCredit: "Photo: Jay Nlper, Unsplash"),
        "chicken-burrito-bowl": Recipe(minutes: 30, steps: [
            step("Simmer ½ cup rice in 1 cup water, covered, for 18 minutes.", timer: 18),
            step("Season 200 g chicken thighs with salt, cumin and chili powder."),
            step("Cook over medium-high heat, about 6 minutes a side, until no pink is left inside.", timer: 12),
            step("Warm half a can of drained black beans."),
            step("Slice the chicken and serve it over the rice with the beans. Add salsa if you have it."),
        ], photoCredit: "Photo: Andrew Relf, Unsplash"),
        "yogurt-banana": Recipe(minutes: 2, steps: [
            step("Spoon 300 g Greek yogurt into a bowl."),
            step("Slice the banana on top. Add a drizzle of honey if you like."),
        ], photoCredit: "Photo: Mitch Fox, Unsplash"),
        "peanut-butter-toast": Recipe(minutes: 5, steps: [
            step("Toast 2 slices of bread."),
            step("Spread 1 tbsp peanut butter on each slice."),
            step("Serve with a cup of milk."),
        ], photoCredit: "Photo: The Design Lady, Unsplash"),
        "cottage-cheese-banana": Recipe(minutes: 2, steps: [
            step("Spoon 225 g cottage cheese into a bowl."),
            step("Slice the banana on top."),
        ], photoCredit: "Photo: Gennady Zakharin, Unsplash"),
        "boiled-eggs-milk": Recipe(minutes: 15, steps: [
            step("Cover 3 eggs with cold water in a pot and bring it to a boil."),
            step("Turn off the heat, cover, and let them sit for 10 minutes.", timer: 10),
            step("Cool them in cold water, then peel. Season with salt and pepper."),
            step("Serve with a cup of milk."),
        ], photoCredit: "Photo: Tamanna Rumee, Unsplash"),
    ]

    private static func step(_ text: String, timer: Int? = nil) -> RecipeStep {
        RecipeStep(text: text, timerMinutes: timer)
    }
}
