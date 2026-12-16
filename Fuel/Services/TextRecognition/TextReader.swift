import CoreGraphics
import Foundation
import Vision

/// One row of text read from a photo, left to right.
struct TextLine: Equatable, Sendable {
    var text: String
    /// Height of the tallest word in the row, as a fraction of the photo's height.
    /// The biggest number on a price tag is almost always the price.
    var height: Double

    init(_ text: String, height: Double = 0.02) {
        self.text = text
        self.height = height
    }
}

/// One piece of text Vision found, with where it sits in the photo.
struct TextBox: Equatable, Sendable {
    var text: String
    /// Normalized to 0...1 with the origin at the bottom left, as Vision reports it.
    var frame: CGRect
}

/// Reads the text in a photo.
///
/// A protocol so the parsers and the photo flow can be tested with fixed text.
protocol TextReader: Sendable {
    /// Reads the whole photo, or only `region` (normalized, origin at the bottom left).
    /// Heights in the result are relative to what was read.
    func lines(in imageData: Data, region: CGRect?) async throws -> [TextLine]
}

extension TextReader {
    func lines(in imageData: Data) async throws -> [TextLine] {
        try await lines(in: imageData, region: nil)
    }
}

enum TextLayout {
    /// Groups words into rows, top to bottom, and joins each row left to right.
    ///
    /// Vision often returns "Calories" and "230" as separate pieces because
    /// they're printed in different sizes. Joining pieces that share a row
    /// gives the parsers "Calories 230", like a person would read it.
    static func rows(from boxes: [TextBox]) -> [TextLine] {
        var rows: [[TextBox]] = []

        for box in boxes.sorted(by: { $0.frame.midY > $1.frame.midY }) {
            if let index = rows.firstIndex(where: { sharesRow(box, with: $0) }) {
                rows[index].append(box)
            } else {
                rows.append([box])
            }
        }

        return rows.map { row in
            let ordered = row.sorted { $0.frame.minX < $1.frame.minX }
            return TextLine(
                ordered.map(\.text).joined(separator: " "),
                height: Double(ordered.map(\.frame.height).max() ?? 0)
            )
        }
    }

    /// Two boxes share a row when each one's middle sits inside the other, vertically.
    /// Checking both ways keeps a tall price from swallowing the small lines beside it,
    /// like "Unit price" and "18.6¢/oz" printed next to a big "$2.97".
    private static func sharesRow(_ box: TextBox, with row: [TextBox]) -> Bool {
        guard let first = row.first else { return false }
        return (first.frame.minY...first.frame.maxY).contains(box.frame.midY)
            && (box.frame.minY...box.frame.maxY).contains(first.frame.midY)
    }
}

/// Reads text on the phone with Apple's Vision framework. Nothing leaves the device.
struct VisionTextReader: TextReader {
    func lines(in imageData: Data, region: CGRect?) async throws -> [TextLine] {
        var request = RecognizeTextRequest()
        if let region {
            request.regionOfInterest = NormalizedRect(normalizedRect: region)
        }
        request.recognitionLevel = .accurate
        // Language correction "fixes" label text like "18g" into words, so it stays off.
        request.usesLanguageCorrection = false

        let observations = try await request.perform(on: imageData)
        let boxes = observations.compactMap { observation -> TextBox? in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            let box = observation.boundingBox
            return TextBox(
                text: text,
                frame: CGRect(x: box.origin.x, y: box.origin.y, width: box.width, height: box.height)
            )
        }
        return TextLayout.rows(from: boxes)
    }
}
