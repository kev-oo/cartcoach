import CoreGraphics
import Foundation

/// Finds the price on a store shelf tag.
///
/// Shelf tags show several numbers: the price, a unit price ("17.6¢/oz"),
/// sometimes a size or an item number. The price is printed biggest, so the
/// tallest money-looking number wins. Unit prices and per-weight prices are skipped.
///
/// The cents are usually printed small and raised, which text recognition
/// reads in odd ways ("$3 24", "$324"), and it sometimes skips the big digits
/// altogether. So a price tag is read several times, zoomed into different
/// parts, and the readings vote.
enum PriceTagParser {
    /// One price found in a row of text.
    struct Candidate: Equatable {
        var price: Double
        /// "$3.24" has cents; "$3" doesn't. Shelf prices almost always show cents,
        /// so a reading with cents beats one without.
        var hasCents: Bool
        var height: Double
    }

    /// Parts of the photo to read again when the whole photo shows no clear price.
    /// Vision often skips very large digits next to small text, and reads them once zoomed in.
    static let retryRegions: [CGRect] = [
        CGRect(x: 0.15, y: 0.15, width: 0.7, height: 0.7),  // middle
        CGRect(x: 0.4, y: 0, width: 0.6, height: 1),        // right side, where most tags print the price
        CGRect(x: 0, y: 0, width: 0.6, height: 1),          // left side
        CGRect(x: 0, y: 0.4, width: 1, height: 0.6),        // top
        CGRect(x: 0, y: 0, width: 1, height: 0.6),          // bottom
    ]

    /// The shelf price in one reading of the photo: prices with cents first, then the tallest.
    static func parse(_ lines: [TextLine]) -> Double? {
        best(in: lines)?.price
    }

    /// The price across several readings of the same photo (the whole photo and zoomed-in parts).
    /// Each reading votes for its best price; cents beat whole dollars, then more votes, then taller text.
    static func parse(readings: [[TextLine]]) -> Double? {
        let votes = readings.compactMap(best(in:))
        let ranked = Dictionary(grouping: votes, by: \.price).values.max { a, b in
            (a[0].hasCents ? 1 : 0, a.count, a.map(\.height).max() ?? 0)
                < (b[0].hasCents ? 1 : 0, b.count, b.map(\.height).max() ?? 0)
        }
        return ranked?.first?.price
    }

    static func best(in lines: [TextLine]) -> Candidate? {
        let all = lines.flatMap { candidates(in: $0) }
        // `max` would return the last of equal elements; this keeps the first (the one higher up).
        return all.reduce(nil as Candidate?) { best, next in
            guard let best else { return next }
            return (next.hasCents ? 1 : 0, next.height) > (best.hasCents ? 1 : 0, best.height) ? next : best
        }
    }

    /// Every plausible price in one row of text, as numbers. Mostly for tests.
    static func prices(in text: String) -> [Double] {
        candidates(in: TextLine(text)).map(\.price)
    }

    static func candidates(in line: TextLine) -> [Candidate] {
        let row = withoutUnitPrices(
            line.text.lowercased().replacing(/(\d),(\d{2})\b/) { "\($0.output.1).\($0.output.2)" }
        )
        func candidate(_ price: Double, cents: Bool) -> Candidate {
            Candidate(price: (price * 100).rounded() / 100, hasCents: cents, height: line.height)
        }

        // Deals like "2 for $5" or "2/$5.00" mean one item costs $2.50.
        if let deal = row.firstMatch(of: /\b(\d{1,2})\s*(?:for|\/)\s*\$\s?(\d{1,3}(?:\.\d{2})?)\b/),
           let count = Double(deal.output.1), let total = Double(deal.output.2), count > 0 {
            return [candidate(total / count, cents: true)]
        }

        // Tags print the cents small and raised, which reads as "$3 24" or runs together as "$324".
        // Groceries under $100 are the norm, so three or four digits after a "$" with no point are dollars and cents.
        if let split = row.firstMatch(of: /\$\s?(\d{1,2})\s?(\d{2})\b(?!\s*(?:\/|per\b|oz\b|lb\b|ct\b|fl\b|g\b|ml\b|%))/),
           !row.contains("."),
           let dollars = Double(split.output.1), let cents = Double(split.output.2) {
            return [candidate(dollars + cents / 100, cents: true)].filter { (0.10...500).contains($0.price) }
        }

        var found: [Candidate] = []
        // "$3.24", "3.24", "$3" — but not "3.24/oz", "$0.18 per lb", "12.5" or part of "1234".
        let money = /(\$\s?|\b)(\d{1,3})(?:\.(\d{2}))?(?!\.?\d)(?!\s*(?:\/|per\b|oz\b|lb\b|ct\b|fl\b|g\b|ml\b|%))/
        for match in row.matches(of: money) {
            let hasDollar = match.output.1.contains("$")
            let cents = match.output.3.flatMap { Double($0) }
            guard hasDollar || cents != nil else { continue }  // a bare "12" could be anything
            if let dollars = Double(match.output.2) {
                found.append(candidate(dollars + (cents ?? 0) / 100, cents: cents != nil))
            }
        }
        return found.filter { (0.10...500).contains($0.price) }
    }

    /// Removes unit prices ("18.6¢/oz", "Unit price $0.27", "$0.18 per lb") but keeps the
    /// rest of the row, since a photo can put the unit price and the shelf price side by side.
    static func withoutUnitPrices(_ row: String) -> String {
        row
            // A bare amount after "Unit price" is only taken as the unit price when it's under $1,
            // so a shelf price read into the same row ("Unit price $2.97") survives.
            .replacing(/unit\s+price\s*:?\s*\$?\s?0?\.\d+/, with: " ")
            .replacing(/\$?\s?\d+(?:\.\d+)?\s*¢\s*(?:\/\s*[a-z]+)?/, with: " ")
            .replacing(/\$?\s?\d+(?:\.\d+)?\s*(?:\/|per\b)\s*[a-z]+/, with: " ")
    }
}
