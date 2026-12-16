import Foundation

/// Photos for the food cards: free Unsplash photos (Unsplash License), listed with their pages in
/// Design/food-photos.json.
nonisolated enum FoodPhotos {
    /// The asset catalog name for an ingredient's photo.
    static func name(_ id: String) -> String { "food-\(id)" }

    /// "Photo: Jakub Kapusnak, Unsplash"
    static func credit(_ id: String) -> String? { photographers[id].map { "Photo: \($0), Unsplash" } }

    private static let photographers: [String: String] = [
        "eggs": "Jakub Kapusnak",
        "chicken-thighs": "Eiliv Aceron",
        "chicken-breast": "Cristian Guillen",
        "ground-turkey": "Olga Drach",
        "greek-yogurt": "micheile henderson",
        "milk": "Kim Leary",
        "cottage-cheese": "Zizi zi",
        "cheese": "Louis Hansel",
        "rice": "Mehmet Keskin",
        "oats": "Łukasz Rawa",
        "bread": "Charles Chen",
        "pasta": "Bozhin Karaivanov",
        "tortillas": "Alimentos Fotogénicos",
        "frozen-broccoli": "Bozhin Karaivanov",
        "frozen-vegetables": "Vitalii Abakumov",
        "bananas": "Giorgio Trovato",
        "canned-tuna": "Ignat Kushnarev",
        "black-beans": "Mikey Frost",
        "lentils": "César Hernández",
        "peanut-butter": "Corleto Peanut butter",
    ]
}
