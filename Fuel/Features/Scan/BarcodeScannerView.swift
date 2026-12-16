import SwiftUI
import Vision
import VisionKit

/// Live camera barcode scanner built on VisionKit's `DataScannerViewController`.
///
/// Works only on a real iPhone. Check `isAvailable` before showing it;
/// the simulator and devices without camera access get the typed-barcode field instead.
struct BarcodeScannerView: UIViewControllerRepresentable {
    /// Pause the camera while a lookup runs or another screen is showing.
    var isActive: Bool
    var onScan: (_ payload: String, _ isUPCE: Bool) -> Void

    /// The device has a camera that can scan.
    static var isSupported: Bool { DataScannerViewController.isSupported }
    /// Scanning can run right now (supported, and camera access is allowed).
    static var isAvailable: Bool { DataScannerViewController.isSupported && DataScannerViewController.isAvailable }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.onScan = onScan
        if isActive, !scanner.isScanning {
            // Start on the next run loop pass, once the camera view is on screen.
            Task { try? scanner.startScanning() }
        } else if !isActive, scanner.isScanning {
            scanner.stopScanning()
        }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onScan: onScan)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onScan: (String, Bool) -> Void

        init(onScan: @escaping (String, Bool) -> Void) {
            self.onScan = onScan
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            for case .barcode(let barcode) in addedItems {
                guard let payload = barcode.payloadStringValue else { continue }
                onScan(payload, barcode.observation.symbology == .upce)
                return
            }
        }
    }
}
