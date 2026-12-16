import Foundation
import Observation

/// What a photo shows, which decides how its text is read.
enum LabelPhotoKind: String, Identifiable, CaseIterable {
    case nutritionLabel, priceTag

    var id: String { rawValue }

    var buttonTitle: String {
        switch self {
        case .nutritionLabel: "Read label"
        case .priceTag: "Read price"
        }
    }

    var accessibilityTitle: String {
        switch self {
        case .nutritionLabel: "Read the nutrition label from a photo"
        case .priceTag: "Read the price from a photo of the shelf tag"
        }
    }

    var systemImage: String {
        switch self {
        case .nutritionLabel: "text.viewfinder"
        case .priceTag: "tag"
        }
    }

    /// What to tell the user when nothing useful was found.
    var notFoundMessage: String {
        switch self {
        case .nutritionLabel: "Couldn't find the numbers on that label. Try a closer photo, straight on, of the Nutrition Facts panel."
        case .priceTag: "Couldn't find a price on that tag. Try a closer photo with the price filling most of it."
        }
    }

    /// Reads the photo with `reader` and pulls out the numbers this kind of photo holds.
    func read(_ imageData: Data, with reader: any TextReader) async throws -> LabelReading {
        let whole = try await reader.lines(in: imageData)
        switch self {
        case .nutritionLabel:
            return NutritionLabelParser.parse(whole)
        case .priceTag:
            // A clear price with cents in the whole photo is enough. Otherwise zoom in and vote.
            if let best = PriceTagParser.best(in: whole), best.hasCents {
                return LabelReading(price: best.price)
            }
            var readings = [whole]
            for region in PriceTagParser.retryRegions {
                readings.append(try await reader.lines(in: imageData, region: region))
            }
            return LabelReading(price: PriceTagParser.parse(readings: readings))
        }
    }
}

/// Reads label numbers from a photo for the product screen.
///
/// The photo itself is never stored or sent anywhere; only the numbers are kept.
@Observable
final class LabelPhotoModel {
    /// The kind of photo being read right now, if any.
    private(set) var reading: LabelPhotoKind?
    /// The last result, shown under the label fields.
    private(set) var note: Note?

    struct Note: Equatable {
        var text: String
        var isProblem: Bool
    }

    private let reader: any TextReader

    init(reader: any TextReader = VisionTextReader()) {
        self.reader = reader
    }

    /// Reads the photo and returns what it found, or `nil` if it found nothing.
    /// The caller fills the form and then calls `didFill` so the note can name the fields.
    func read(_ imageData: Data, as kind: LabelPhotoKind) async -> LabelReading? {
        reading = kind
        note = nil
        defer { reading = nil }

        do {
            let result = try await kind.read(imageData, with: reader)
            if result.isEmpty {
                note = Note(text: kind.notFoundMessage, isProblem: true)
                return nil
            }
            return result
        } catch {
            note = Note(text: "Couldn't read that photo. Try taking it again.", isProblem: true)
            return nil
        }
    }

    /// Records which fields the photo filled, as "Read the protein, servings, and calories from the photo."
    func didFill(_ fields: [LabelDraft.Field]) {
        let names = fields.map(\.spokenName)
        note = Note(
            text: "Read the \(names.formatted(.list(type: .and))) from the photo. Check \(fields.count == 1 ? "it" : "them") against the package.",
            isProblem: false
        )
    }

    func clearNote() {
        note = nil
    }
}
