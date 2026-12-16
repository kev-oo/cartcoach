import SwiftUI

/// The scanner, full screen over the app: the camera with white corners, Barcode and Food label modes,
/// and a typed barcode when there's no camera. Tips show the first time and from the ? button.
struct ScanSheet: View {
    enum Mode: Hashable { case barcode, label }

    @State private var model: ScanModel
    @State private var mode: Mode = .barcode
    @State private var typedBarcode = ""
    @State private var showingTips = false
    @State private var addingFromLabel = false
    @AppStorage("scan.tipsSeen") private var tipsSeen = false
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss

    init(lookup: any FoodLookup = OpenFoodFactsClient()) {
        _model = State(initialValue: ScanModel(lookup: lookup))
    }

    /// The camera reads barcodes only while nothing else is going on.
    private var cameraIsActive: Bool {
        mode == .barcode && model.product == nil && !model.isSearching && !isTyping && !showingTips
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if BarcodeScannerView.isAvailable {
                    BarcodeScannerView(isActive: cameraIsActive) { payload, isUPCE in
                        Task { await model.scanned(payload, isUPCE: isUPCE) }
                    }
                    .ignoresSafeArea()
                }
                VStack(spacing: 0) {
                    topBar
                    Spacer(minLength: 16)
                    center
                    Spacer(minLength: 16)
                    bottomBar
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $model.product) { product in
                ProductScreen(product: product)
            }
            .navigationDestination(isPresented: $addingFromLabel) {
                ProductScreen(product: FoodProduct(barcode: "", name: ""))
            }
            .animation(Motion.enter, value: model.status)
            .animation(Motion.feedback, value: mode)
            .sensoryFeedback(.impact(weight: .light), trigger: model.isSearching) { _, searching in searching }
            .sensoryFeedback(.warning, trigger: model.status) { _, status in
                if case .failed = status { true } else { false }
            }
            .sheet(isPresented: $showingTips) {
                ScanTips { showingTips = false }
                    .presentationDetents([.large])
            }
            .onAppear {
                if !tipsSeen {
                    tipsSeen = true
                    showingTips = true
                }
            }
        }
    }

    // MARK: Top

    private var topBar: some View {
        HStack {
            DarkRoundButton("xmark", label: "Close") { dismiss() }
            Spacer()
            DarkRoundButton("questionmark", label: "Scanning tips") { showingTips = true }
        }
        .padding(.top, 8)
    }

    // MARK: Middle

    private var center: some View {
        VStack(spacing: 20) {
            ZStack {
                if !BarcodeScannerView.isAvailable && mode == .barcode {
                    BarcodeArt(digits: "0 689544 083016")
                        .frame(width: 176, height: 96)
                        .opacity(0.5)
                }
                if mode == .barcode {
                    ViewfinderFrame(isLive: cameraIsActive, color: .white)
                        .frame(width: 280, height: 170)
                } else {
                    ViewfinderCorners(length: 36, radius: 20)
                        .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                        .frame(width: 280, height: 360)
                        .overlay {
                            Text("Snap the nutrition label")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .accessibilityHidden(true)
                }
            }
            if case .searching(let barcode) = model.status {
                LookingUpPill(barcode: barcode)
                    .transition(.opacity.combined(with: .offset(y: 8)))
            }
            if case .failed(let error, let barcode) = model.status {
                ErrorCallout(error: error, barcode: barcode, model: model)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if mode == .barcode && !BarcodeScannerView.isAvailable {
                noCamera
            }
        }
    }

    /// In the simulator, or with camera access off: type the barcode, or try a sample in debug builds.
    private var noCamera: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(BarcodeScannerView.isSupported ? "Allow camera access to scan, or type the barcode" : "No camera here. Type the barcode")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
            HStack(spacing: 8) {
                TextField("", text: $typedBarcode, prompt: Text("Barcode number").foregroundStyle(.white.opacity(0.45)))
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.white)
                    .keyboardType(.numberPad)
                    .focused($isTyping)
                    .padding(.horizontal, 20)
                    .frame(height: 52)
                    .background(.white.opacity(0.14), in: .capsule)
                Button("Look up") {
                    isTyping = false
                    Task { await model.lookUp(typedBarcode) }
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 20)
                .frame(height: 52)
                .background(.white, in: .capsule)
                .opacity(canLookUpTyped ? 1 : 0.5)
                .disabled(!canLookUpTyped)
            }
            #if DEBUG
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SampleBarcode.all) { sample in
                        Button(sample.name) {
                            Task { await model.lookUp(sample.barcode) }
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .background(.white.opacity(0.14), in: .capsule)
                        .disabled(model.isSearching)
                    }
                }
            }
            .scrollClipDisabled()
            #endif
        }
    }

    private var canLookUpTyped: Bool {
        typedBarcode.filter(\.isNumber).count >= 8 && !model.isSearching
    }

    // MARK: Bottom

    private var bottomBar: some View {
        VStack(spacing: 20) {
            HStack(spacing: 12) {
                modeButton(.barcode, title: "Barcode", icon: "barcode")
                modeButton(.label, title: "Food label", icon: "list.bullet.rectangle.portrait")
            }
            if mode == .label {
                Button {
                    addingFromLabel = true
                } label: {
                    Circle()
                        .fill(.white)
                        .frame(width: 68, height: 68)
                        .padding(6)
                        .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 3))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Snap the label")
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
            Text("Nutrition data from Open Food Facts")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private func modeButton(_ value: Mode, title: String, icon: String) -> some View {
        let selected = mode == value
        return Button {
            mode = value
            isTyping = false
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(selected ? Color.black : Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(selected ? Color.white : Color.white.opacity(0.14), in: .rect(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A round button on the dark camera.
private struct DarkRoundButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    init(_ systemImage: String, label: String, action: @escaping () -> Void) {
        self.systemImage = systemImage
        self.label = label
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.18), in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Pieces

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
    ScanSheet(lookup: PreviewSamples.StubLookup(result: .success(PreviewSamples.greekYogurt)))
        .modelContainer(PreviewSamples.container)
}

#Preview("Not in database") {
    ScanSheet(lookup: PreviewSamples.StubLookup(result: .failure(.notFound)))
        .modelContainer(PreviewSamples.container)
}
