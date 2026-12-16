import SwiftUI

/// The Scan tab: point the camera at a barcode (or type it) to look a product up.
struct ScanScreen: View {
    @State private var model: ScanModel
    @State private var typedBarcode = ""
    @FocusState private var isTyping: Bool

    init(lookup: any FoodLookup = OpenFoodFactsClient()) {
        _model = State(initialValue: ScanModel(lookup: lookup))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    cameraPanel
                    if case .failed(let error, let barcode) = model.status {
                        ErrorCallout(error: error, barcode: barcode, model: model)
                    }
                    typeBarcodeSection
                    #if DEBUG
                    sampleSection
                    #endif
                    Text("Nutrition data from Open Food Facts")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Scan")
            .navigationDestination(item: $model.product) { product in
                ProductScreen(product: product)
            }
        }
    }

    // MARK: Camera

    private var cameraPanel: some View {
        ZStack(alignment: .bottom) {
            if BarcodeScannerView.isAvailable {
                BarcodeScannerView(isActive: model.product == nil && !model.isSearching && !isTyping) { payload, isUPCE in
                    Task { await model.scanned(payload, isUPCE: isUPCE) }
                }
            } else {
                CameraUnavailableView(isSupported: BarcodeScannerView.isSupported)
                    // Fill the panel so the "Looking up" pill sits at its bottom edge, not over this text.
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if case .searching(let barcode) = model.status {
                Label {
                    Text("Looking up \(barcode)…")
                } icon: {
                    ProgressView()
                }
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.regularMaterial, in: .capsule)
                .padding(.bottom, 16)
            }
        }
        .frame(height: 320)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    // MARK: Typing

    private var canLookUpTyped: Bool {
        typedBarcode.filter(\.isNumber).count >= 8 && !model.isSearching
    }

    private var typeBarcodeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Or type the barcode")
                .font(.headline)
            HStack(spacing: 12) {
                TextField("Numbers under the bars", text: $typedBarcode)
                    .keyboardType(.numberPad)
                    .focused($isTyping)
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
                Button("Look up") {
                    isTyping = false
                    Task { await model.lookUp(typedBarcode) }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canLookUpTyped)
            }
        }
    }

    // MARK: Samples (debug builds only)

    #if DEBUG
    private var sampleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Try a sample")
                .font(.headline)
            Text("Real products, for testing without a camera.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SampleBarcode.all) { sample in
                        Button(sample.name) {
                            Task { await model.lookUp(sample.barcode) }
                        }
                        .buttonStyle(.bordered)
                        .disabled(model.isSearching)
                    }
                }
            }
        }
    }
    #endif
}

// MARK: - Pieces

/// Shown instead of the camera in the simulator, or when camera access is off.
private struct CameraUnavailableView: View {
    let isSupported: Bool

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "barcode.viewfinder")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            if isSupported {
                Text("Allow camera access to scan barcodes.")
                    .multilineTextAlignment(.center)
                if let settings = URL(string: UIApplication.openSettingsURLString) {
                    Link("Open Settings", destination: settings)
                        .buttonStyle(.bordered)
                }
            } else {
                Text("Scanning needs an iPhone camera.\nType a barcode below instead.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
    }
}

/// Explains a failed lookup and offers the one useful next step.
private struct ErrorCallout: View {
    let error: FoodLookupError
    let barcode: String
    let model: ScanModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.circle")
                    .font(.title3)
                    .foregroundStyle(.orange)
                Text(error.message)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Dismiss", systemImage: "xmark") {
                    model.dismissError()
                }
                .labelStyle(.iconOnly)
                .foregroundStyle(.secondary)
            }

            switch error {
            case .notFound:
                Button("Add it from the label") {
                    model.enterFromLabel(barcode: barcode)
                }
                .buttonStyle(.bordered)
            case .offline, .unavailable:
                Button("Try again") {
                    Task { await model.lookUp(barcode) }
                }
                .buttonStyle(.bordered)
            case .invalidBarcode:
                EmptyView()
            }
        }
        .padding(16)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16))
    }
}

#Preview("Found") {
    ScanScreen(lookup: PreviewSamples.StubLookup(result: .success(PreviewSamples.greekYogurt)))
        .modelContainer(PreviewSamples.container)
}

#Preview("Not in database") {
    ScanScreen(lookup: PreviewSamples.StubLookup(result: .failure(.notFound)))
        .modelContainer(PreviewSamples.container)
}
