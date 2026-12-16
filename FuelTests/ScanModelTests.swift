import Foundation
import Testing
@testable import Fuel

/// A food lookup that records every barcode it's asked for.
final class RecordingLookup: FoodLookup {
    var result: Result<FoodProduct, FoodLookupError>
    private(set) var requested: [String] = []

    init(_ result: Result<FoodProduct, FoodLookupError>) {
        self.result = result
    }

    func product(forBarcode barcode: String) async throws(FoodLookupError) -> FoodProduct {
        requested.append(barcode)
        return try result.get()
    }
}

@Suite("Scan flow")
struct ScanModelTests {
    @Test func foundProductOpens() async {
        let lookup = RecordingLookup(.success(PreviewSamples.greekYogurt))
        let model = ScanModel(lookup: lookup)

        await model.lookUp("689544083016")

        #expect(lookup.requested == ["0689544083016"])  // normalized before the lookup
        #expect(model.product == PreviewSamples.greekYogurt)
        #expect(model.status == .idle)
    }

    @Test func invalidBarcodeNeverHitsTheNetwork() async {
        let lookup = RecordingLookup(.success(PreviewSamples.greekYogurt))
        let model = ScanModel(lookup: lookup)

        await model.lookUp("12345")

        #expect(lookup.requested.isEmpty)
        #expect(model.status == .failed(.invalidBarcode, barcode: "12345"))
        #expect(model.product == nil)
    }

    @Test func unknownProductCanBeEnteredByHand() async {
        let model = ScanModel(lookup: RecordingLookup(.failure(.notFound)))

        await model.lookUp("0689544083016")
        #expect(model.status == .failed(.notFound, barcode: "0689544083016"))

        model.enterFromLabel(barcode: "0689544083016")
        #expect(model.status == .idle)
        #expect(model.product?.barcode == "0689544083016")
        #expect(model.product?.name == "")
    }

    @Test func cameraIgnoresTheSameBarcodeForAFewSeconds() async {
        let lookup = RecordingLookup(.failure(.offline))
        let model = ScanModel(lookup: lookup)
        let start = Date(timeIntervalSince1970: 0)

        await model.scanned("0689544083016", isUPCE: false, now: start)
        await model.scanned("0689544083016", isUPCE: false, now: start.addingTimeInterval(1))
        #expect(lookup.requested.count == 1)

        await model.scanned("0689544083016", isUPCE: false, now: start.addingTimeInterval(ScanModel.repeatScanDelay + 1))
        #expect(lookup.requested.count == 2)
    }

    @Test func cameraIsIgnoredWhileAProductIsOpen() async {
        let lookup = RecordingLookup(.success(PreviewSamples.greekYogurt))
        let model = ScanModel(lookup: lookup)

        await model.lookUp("0689544083016")
        await model.scanned("0643843714507", isUPCE: false)

        #expect(lookup.requested == ["0689544083016"])
    }
}
