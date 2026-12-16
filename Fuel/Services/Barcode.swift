import Foundation

/// Cleans up scanned or typed barcodes so every code reaches the food
/// database in one standard form.
///
/// - UPC-A (12 digits, most US groceries) becomes EAN-13 with a leading zero,
///   which is how Open Food Facts stores it.
/// - UPC-E (8 digits, small items like soda cans) is expanded to its full
///   UPC-A form first.
/// - The last digit is a check digit, so typos are caught before any lookup.
enum Barcode {
    /// Returns the normalized barcode, or `nil` if it isn't a valid product barcode.
    /// - Parameter isUPCE: Pass `true` when the scanner reported a UPC-E symbol.
    ///   Typed 8-digit codes try EAN-8 first, then UPC-E.
    static func normalize(_ raw: String, isUPCE: Bool = false) -> String? {
        let allowed = raw.allSatisfy { ($0.isASCII && $0.isNumber) || $0 == " " || $0 == "-" }
        guard allowed else { return nil }
        let digits = raw.filter(\.isNumber)

        switch digits.count {
        case 8:
            if !isUPCE, hasValidCheckDigit(digits) { return digits }
            return expandUPCE(digits).flatMap { normalize($0) }
        case 12:
            return normalize("0" + digits)
        case 13, 14:
            return hasValidCheckDigit(digits) ? digits : nil
        default:
            return nil
        }
    }

    /// GTIN check digit (works for EAN-8, UPC-A, EAN-13 and GTIN-14):
    /// from the right, the digits before the check digit are weighted 3, 1, 3, 1…
    static func hasValidCheckDigit(_ code: String) -> Bool {
        let values = code.compactMap(\.wholeNumberValue)
        guard values.count == code.count, values.count >= 8, let check = values.last else { return false }

        let sum = values.dropLast().reversed().enumerated().reduce(0) { total, entry in
            total + entry.element * (entry.offset.isMultiple(of: 2) ? 3 : 1)
        }
        return (10 - sum % 10) % 10 == check
    }

    /// Expands an 8-digit UPC-E code to its 12-digit UPC-A form.
    static func expandUPCE(_ code: String) -> String? {
        let d = code.compactMap(\.wholeNumberValue)
        guard d.count == 8, d[0] == 0 || d[0] == 1 else { return nil }

        let system = d[0], check = d[7]
        let m = Array(d[1...6])
        let body: [Int]
        switch m[5] {
        case 0, 1, 2: body = [m[0], m[1], m[5], 0, 0, 0, 0, m[2], m[3], m[4]]
        case 3: body = [m[0], m[1], m[2], 0, 0, 0, 0, 0, m[3], m[4]]
        case 4: body = [m[0], m[1], m[2], m[3], 0, 0, 0, 0, 0, m[4]]
        default: body = [m[0], m[1], m[2], m[3], m[4], 0, 0, 0, 0, m[5]]
        }
        return ([system] + body + [check]).map(String.init).joined()
    }
}
