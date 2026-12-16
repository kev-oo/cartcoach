import Foundation

/// Real barcodes for trying the app without a camera (the simulator has none).
/// Only shown in debug builds.
struct SampleBarcode: Identifiable {
    let name: String
    let barcode: String

    var id: String { barcode }

    static let all: [SampleBarcode] = [
        SampleBarcode(name: "Fage Greek yogurt", barcode: "0689544083016"),
        SampleBarcode(name: "Premier Protein shake", barcode: "0643843714507"),
        SampleBarcode(name: "Clif Bar", barcode: "0722252100900"),
        SampleBarcode(name: "Lay's chips", barcode: "0028400090858"),
        SampleBarcode(name: "Not in database", barcode: "0011110838049"),
    ]
}
