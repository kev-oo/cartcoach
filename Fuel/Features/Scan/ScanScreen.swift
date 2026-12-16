import SwiftUI

/// The Scan tab: point the camera at a barcode (or type it) to look a product up.
struct ScanScreen: View {
    @State private var model: ScanModel
    @State private var typedBarcode = ""
    @State private var appeared = false
    @FocusState private var isTyping: Bool

    init(lookup: any FoodLookup = OpenFoodFactsClient()) {
        _model = State(initialValue: ScanModel(lookup: lookup))
    }

    /// The camera reads barcodes only while nothing else is going on.
    private var cameraIsActive: Bool {
        model.product == nil && !model.isSearching && !isTyping
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("See how much protein each dollar buys")
                            .foregroundStyle(.secondary)
                            .entrance(appeared, order: 0)
                        cameraPanel
                            .entrance(appeared, order: 1)
                    }
                    if case .failed(let error, let barcode) = model.status {
                        ErrorCallout(error: error, barcode: barcode, model: model)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    typeBarcodeSection
                        .entrance(appeared, order: 2)
                    #if DEBUG
                    sampleSection
                        .entrance(appeared, order: 3)
                    #endif
                    Text("Nutrition data from Open Food Facts")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .entrance(appeared, order: 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 24)
                .animation(Motion.enter, value: model.status)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Scan")
            .navigationDestination(item: $model.product) { product in
                ProductScreen(product: product)
            }
            .onAppear { appeared = true }
            // A light tap when a barcode is read or typed, a warning when the lookup fails.
            .sensoryFeedback(.impact(weight: .light), trigger: model.isSearching) { _, searching in searching }
            .sensoryFeedback(.warning, trigger: model.status) { _, status in
                if case .failed = status { true } else { false }
            }
        }
    }

    // MARK: Camera

    private var cameraPanel: some View {
        ZStack {
            Brand.forest
            if BarcodeScannerView.isAvailable {
                BarcodeScannerView(isActive: cameraIsActive) { payload, isUPCE in
                    Task { await model.scanned(payload, isUPCE: isUPCE) }
                }
                ViewfinderFrame(isLive: cameraIsActive)
                    .frame(width: 248, height: 144)
            } else {
                CameraUnavailableView(isSupported: BarcodeScannerView.isSupported)
            }
        }
        .frame(height: 320)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) {
            if case .searching(let barcode) = model.status {
                LookingUpPill(barcode: barcode)
                    .padding(.bottom, 16)
                    .transition(.opacity.combined(with: .offset(y: 8)))
            }
        }
        .clipShape(.rect(cornerRadius: 20))
    }

    // MARK: Typing

    private var canLookUpTyped: Bool {
        typedBarcode.filter(\.isNumber).count >= 8 && !model.isSearching
    }

    private var typeBarcodeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Or type the barcode")
                .font(.body.weight(.medium))
            HStack(spacing: 12) {
                TextField("Barcode number", text: $typedBarcode)
                    // Even-width digits, so a long code lines up like the one printed on the package.
                    .font(.body.monospacedDigit())
                    .keyboardType(.numberPad)
                    .focused($isTyping)
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
                Button("Look up") {
                    isTyping = false
                    Task { await model.lookUp(typedBarcode) }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canLookUpTyped)
            }
        }
    }

    // MARK: Samples (debug builds only)

    #if DEBUG
    private var sampleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Try a sample")
                    .font(.body.weight(.medium))
                Text("Real products, for testing without a camera")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SampleBarcode.all) { sample in
                        Button(sample.name) {
                            Task { await model.lookUp(sample.barcode) }
                        }
                        .buttonStyle(QuietButtonStyle())
                        .disabled(model.isSearching)
                    }
                }
            }
            .scrollClipDisabled()
        }
    }
    #endif
}

// MARK: - Pieces

/// Fills the forest panel in the simulator, or when camera access is off:
/// a drawn barcode inside the gold corners, and what to do instead.
private struct CameraUnavailableView: View {
    let isSupported: Bool

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                BarcodeArt(digits: "0 689544 083016")
                    .frame(width: 176, height: 96)
                ViewfinderFrame(isLive: false)
                    .frame(width: 248, height: 144)
            }
            VStack(spacing: 12) {
                Text(isSupported
                     ? "Allow camera access to scan barcodes"
                     : "Scanning needs an iPhone camera.\nType a barcode below instead.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Brand.cream.opacity(0.8))
                if isSupported, let settings = URL(string: UIApplication.openSettingsURLString) {
                    Link("Open Settings", destination: settings)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Brand.forest)
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .background(Brand.cream, in: .rect(cornerRadius: 10))
                }
            }
            .padding(.horizontal, 24)
        }
    }
}

/// "Looking up 0 689544 083016" over the bottom of the panel while a lookup runs.
private struct LookingUpPill: View {
    let barcode: String

    var body: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
            Text("Looking up")
            Text(barcode)
                .monospaced()
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .padding(.horizontal, 16)
        .frame(height: 40)
        .background(.regularMaterial, in: .capsule)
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
                .buttonStyle(QuietButtonStyle())
            case .offline, .unavailable:
                Button("Try again") {
                    Task { await model.lookUp(barcode) }
                }
                .buttonStyle(QuietButtonStyle())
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
