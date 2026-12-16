import Foundation
import Observation

/// State for the Scan tab: takes barcodes from the camera or keyboard,
/// looks them up, and hands a product to the product screen.
@Observable
final class ScanModel {
    enum Status: Equatable {
        case idle
        case searching(barcode: String)
        case failed(FoodLookupError, barcode: String)
    }

    private(set) var status: Status = .idle

    /// Set when a product is ready. The scan screen navigates to it;
    /// going back sets it to `nil` and scanning resumes.
    var product: FoodProduct?

    var isSearching: Bool {
        if case .searching = status { true } else { false }
    }

    private let lookup: any FoodLookup
    private var latestRequest = 0
    private var lastScan: (barcode: String, at: Date)?

    /// How long the camera ignores the same barcode after reading it.
    static let repeatScanDelay: TimeInterval = 3

    init(lookup: any FoodLookup = OpenFoodFactsClient()) {
        self.lookup = lookup
    }

    /// Called by the camera for each barcode it reads.
    /// Ignored while busy, and for a few seconds after the same code was read.
    func scanned(_ raw: String, isUPCE: Bool, now: Date = .now) async {
        guard product == nil, !isSearching else { return }
        if let lastScan, lastScan.barcode == raw, now.timeIntervalSince(lastScan.at) < Self.repeatScanDelay {
            return
        }
        lastScan = (raw, now)
        await lookUp(raw, isUPCE: isUPCE)
    }

    /// Looks up a scanned or typed barcode. Only the newest request wins.
    func lookUp(_ raw: String, isUPCE: Bool = false) async {
        guard let barcode = Barcode.normalize(raw, isUPCE: isUPCE) else {
            status = .failed(.invalidBarcode, barcode: raw)
            return
        }

        latestRequest += 1
        let request = latestRequest
        status = .searching(barcode: barcode)

        do {
            let found = try await lookup.product(forBarcode: barcode)
            guard request == latestRequest else { return }
            status = .idle
            product = found
        } catch {
            guard request == latestRequest else { return }
            status = .failed(error, barcode: barcode)
        }
    }

    /// Opens a blank product so the user can enter it from the label.
    func enterFromLabel(barcode: String) {
        status = .idle
        product = FoodProduct(barcode: barcode, name: "")
    }

    func dismissError() {
        status = .idle
    }
}
