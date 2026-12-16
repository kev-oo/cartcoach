import Testing
@testable import Fuel

@Suite("Barcode cleanup")
struct BarcodeTests {
    @Test func upcAGainsLeadingZero() {
        #expect(Barcode.normalize("689544083016") == "0689544083016")
    }

    @Test func ean13StaysTheSame() {
        #expect(Barcode.normalize("0689544083016") == "0689544083016")
        #expect(Barcode.normalize("3017620422003") == "3017620422003")
    }

    @Test func spacesAndDashesAreIgnored() {
        #expect(Barcode.normalize(" 0 689544-08301 6 ") == "0689544083016")
    }

    @Test func ean8IsKept() {
        #expect(Barcode.normalize("96385074") == "96385074")
    }

    @Test func upcEIsExpanded() {
        // UPC-E 04252614 is UPC-A 042100005264.
        #expect(Barcode.expandUPCE("04252614") == "042100005264")
        #expect(Barcode.normalize("04252614", isUPCE: true) == "0042100005264")
        // Typed without a hint: not a valid EAN-8, so it's tried as UPC-E.
        #expect(Barcode.normalize("04252614") == "0042100005264")
    }

    @Test("Rejects bad input", arguments: [
        "0689544083017",  // wrong check digit
        "12345",          // too short
        "",               // empty
        "abc0689544083016",  // letters
        "123456789012345",   // too long
    ])
    func rejectsBadInput(_ raw: String) {
        #expect(Barcode.normalize(raw) == nil)
    }
}
