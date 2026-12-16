import PhotosUI
import SwiftData
import SwiftUI

/// Shows how much protein a product gives per dollar, lets the user correct
/// the label numbers, and saves it to the pantry with "Bought it".
struct ProductScreen: View {
    let product: FoodProduct

    @State private var draft: LabelDraft
    @State private var didSave = false
    /// When the user last bought this barcode, if they have. Their numbers from then pre-fill the form.
    @State private var lastBought: Date?
    @State private var didPrefill = false
    /// Where it's being bought. Starts on the user's last store.
    @State private var store: String?
    @State private var photos = LabelPhotoModel()
    /// Asking "camera or photo library" for this kind of photo.
    @State private var choosingSource: LabelPhotoKind?
    @State private var cameraKind: LabelPhotoKind?
    @State private var showingLibrary = false
    /// Kept apart from `showingLibrary`: the picker closes before it hands over the photo,
    /// so tying the two together would forget what kind of photo was picked.
    @State private var libraryKind: LabelPhotoKind?
    @State private var libraryItem: PhotosPickerItem?
    @FocusState private var focusedField: LabelDraft.Field?
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \PantryItem.boughtAt, order: .reverse) private var pantry: [PantryItem]
    @AppStorage(SetupKeys.store) private var setupStore = ""

    init(product: FoodProduct) {
        self.product = product
        _draft = State(initialValue: LabelDraft(product: product))
    }

    /// Entered by hand because the database didn't have it.
    private var isNewProduct: Bool { product.name.isEmpty }

    var body: some View {
        Form {
            Section {
                ProductHeader(product: product, name: draft.trimmedName)
            }

            if isNewProduct {
                Section("Product name") {
                    TextField("Like Greek yogurt, 32 oz", text: $draft.name)
                        .focused($focusedField, equals: .name)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .price }
                }
            }

            Section {
                ValueSummary(value: draft.value)
            }

            Section {
                HStack(spacing: 12) {
                    ForEach(LabelPhotoKind.allCases) { kind in
                        PhotoButton(kind: kind, isReading: photos.reading == kind) {
                            startPhoto(kind)
                        }
                    }
                }
                .disabled(photos.reading != nil)
                .listRowSeparator(.hidden, edges: .bottom)
                NumberRow("Price", unit: "$", text: $draft.price, field: .price, focus: $focusedField)
                NumberRow("Protein per serving", unit: "g", text: $draft.proteinPerServing, field: .protein, focus: $focusedField)
                NumberRow("Servings per container", unit: nil, text: $draft.servingsPerPackage, field: .servings, focus: $focusedField)
                NumberRow("Calories per serving", unit: nil, text: $draft.caloriesPerServing, field: .calories, focus: $focusedField, isOptional: true)
            } header: {
                Text("From the label")
            } footer: {
                labelFooter
            }

            Section("Store") {
                StorePicker(choices: storeChoices, selection: $store)
                    .listRowInsets(EdgeInsets())
            }

            if storePrices.count >= 2 {
                Section {
                    StorePriceList(prices: storePrices)
                } header: {
                    Text("Your prices at each store")
                } footer: {
                    if let summary = StorePriceList.summary(of: storePrices) { Text(summary) }
                }
            }

            if !betterBuys.isEmpty {
                Section("More protein per dollar, from your pantry") {
                    ForEach(betterBuys) { PantryRow(item: $0) }
                }
            }
        }
        .navigationTitle(isNewProduct ? "New product" : "Product")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            // Hidden while typing so it doesn't ride up with the keyboard and cover the fields.
            if focusedField == nil { saveBar }
        }
        .sensoryFeedback(.success, trigger: didSave)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
        .onAppear(perform: prefill)
        .confirmationDialog(
            choosingSource?.buttonTitle ?? "",
            isPresented: Binding(get: { choosingSource != nil }, set: { if !$0 { choosingSource = nil } }),
            titleVisibility: .hidden,
            presenting: choosingSource
        ) { kind in
            Button("Take a photo") { cameraKind = kind }
            Button("Choose from photos") { openLibrary(for: kind) }
        }
        .fullScreenCover(item: $cameraKind) { kind in
            CameraPicker { data in read(data, as: kind) }
                .ignoresSafeArea()
        }
        .photosPicker(
            isPresented: $showingLibrary,
            selection: $libraryItem,
            matching: .images
        )
        .onChange(of: libraryItem) { _, item in
            guard let item, let kind = libraryKind else { return }
            libraryItem = nil
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    read(data, as: kind)
                }
            }
        }
    }

    // MARK: Pieces

    private var labelFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let note = photos.note {
                Label(note.text, systemImage: note.isProblem ? "exclamationmark.triangle" : "checkmark.circle")
                    .foregroundStyle(note.isProblem ? Color.orange : Color.primary)
            }
            ForEach(draft.warnings, id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
            if photos.note != nil {
                // The photo note already says where the numbers came from.
            } else if let lastBought {
                Text("Filled in from when you bought it on \(lastBought.formatted(.dateTime.month(.abbreviated).day())). Update the price if it changed.")
            } else if isNewProduct {
                Text("Copy the numbers from the Nutrition Facts label, or read them from a photo.")
            } else {
                Text("Filled in from Open Food Facts where possible. Check it against the label: servings per container is often missing.")
            }
        }
    }

    private var saveBar: some View {
        Button(action: save) {
            Label(didSave ? "Added to pantry" : "Bought it", systemImage: didSave ? "checkmark" : "cart.badge.plus")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!draft.canSave || didSave)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.bar)
    }

    /// The built-in stores and the user's own, plus one just typed in "Other".
    private var storeChoices: [String] {
        let choices = Stores.choices(from: pantry)
        guard let store, !choices.contains(store) else { return choices }
        return choices + [store]
    }

    /// The user's latest price for this barcode at each store, cheapest first.
    private var storePrices: [StorePrice] {
        StorePrice.latest(barcode: product.barcode, in: pantry)
    }

    /// Up to three things already in the pantry that beat this product, one per product.
    private var betterBuys: [PantryItem] {
        guard let current = draft.value?.gramsPerDollar else { return [] }
        // Products added without a barcode are told apart by name.
        func key(barcode: String, name: String) -> String { barcode.isEmpty ? "name:\(name)" : barcode }
        var seen: Set<String> = [key(barcode: product.barcode, name: draft.trimmedName)]
        return pantry
            .filter { seen.insert(key(barcode: $0.barcode, name: $0.name)).inserted }
            .filter { ($0.value.gramsPerDollar ?? 0) > current }
            .sorted { ($0.value.gramsPerDollar ?? 0) > ($1.value.gramsPerDollar ?? 0) }
            .prefix(3)
            .map { $0 }
    }

    // MARK: Actions

    /// Fills the form from the user's last purchase of this barcode, then focuses
    /// the first thing still missing. Runs once, not again after a sheet closes.
    private func prefill() {
        guard !didPrefill else { return }
        didPrefill = true
        store = Stores.lastUsed(in: pantry, fallback: setupStore.isEmpty ? nil : setupStore)

        // Products without a barcode have nothing to match on.
        if !product.barcode.isEmpty, let last = pantry.first(where: { $0.barcode == product.barcode }) {
            draft.fill(from: last.reading)
            if draft.trimmedName.isEmpty { draft.name = last.name }
            lastBought = last.boughtAt
        }

        if isNewProduct && draft.trimmedName.isEmpty {
            focusedField = .name
        } else if draft.price.isEmpty {
            focusedField = .price
        }
    }

    private func startPhoto(_ kind: LabelPhotoKind) {
        focusedField = nil
        photos.clearNote()
        if CameraPicker.isAvailable {
            choosingSource = kind
        } else {
            openLibrary(for: kind)  // no camera (the simulator): go straight to the photo library
        }
    }

    private func openLibrary(for kind: LabelPhotoKind) {
        libraryKind = kind
        showingLibrary = true
    }

    private func read(_ data: Data, as kind: LabelPhotoKind) {
        Task {
            guard let reading = await photos.read(data, as: kind) else { return }
            photos.didFill(draft.fill(from: reading))
        }
    }

    private func save() {
        guard let value = draft.value, draft.canSave else { return }
        var saved = product
        saved.name = draft.trimmedName
        modelContext.insert(PantryItem(product: saved, value: value, store: store))
        focusedField = nil
        didSave = true

        Task {
            try? await Task.sleep(for: .milliseconds(700))
            dismiss()
        }
    }
}

// MARK: - Photo button

private struct PhotoButton: View {
    let kind: LabelPhotoKind
    let isReading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if isReading {
                    ProgressView()
                } else {
                    Label(kind.buttonTitle, systemImage: kind.systemImage)
                }
            }
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .frame(maxWidth: .infinity, minHeight: 28)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(isReading ? "Reading the photo" : kind.accessibilityTitle)
    }
}

// MARK: - Header

private struct ProductHeader: View {
    let product: FoodProduct
    let name: String

    var body: some View {
        HStack(spacing: 16) {
            AsyncImage(url: product.imageURL) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Image(systemName: "takeoutbag.and.cup.and.straw")
                    .font(.title)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 64, height: 64)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
            .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(name.isEmpty ? "Unnamed product" : name)
                    .font(.headline)
                    .foregroundStyle(name.isEmpty ? .secondary : .primary)
                if let brand = product.brand {
                    Text(brand)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let serving = product.servingSize {
                    Text("Serving: \(serving)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Value summary

/// The big answer: the grade, grams of protein per dollar, and what a meal's worth costs.
struct ValueSummary: View {
    let value: ProteinValue?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if let value, value.gramsPerDollar != nil {
                Divider()
                details(for: value)
            }
        }
        .padding(.vertical, 8)
    }

    private var header: some View {
        HStack(spacing: 16) {
            GradeBadge(grade: value?.grade, size: .large)

            VStack(alignment: .leading, spacing: 4) {
                if let value, let gramsPerDollar = value.gramsPerDollar, let grade = value.grade {
                    Text("\(Format.wholeNumber(gramsPerDollar)) g protein per $1")
                        .font(.title3.weight(.semibold))
                    Text(grade.verdict)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(grade.color)
                } else {
                    Text("Add the price")
                        .font(.title3.weight(.semibold))
                    Text("Enter the price, protein and servings to see how much protein each dollar buys.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func details(for value: ProteinValue) -> some View {
        VStack(spacing: 0) {
            if let meal = value.costPerMeal {
                StatCard(icon: "dollarsign", tint: Brand.gold,
                         label: "Per \(Format.wholeNumber(ProteinValue.mealProtein)) g of protein",
                         value: Format.money(meal), inset: 0)
                    .padding(.vertical, 8)
            }
            StatCard(icon: Macro.protein.icon, tint: Macro.protein.tint, label: "Protein in the container",
                     value: Format.grams(value.totalProtein), inset: 0)
                .padding(.vertical, 8)
            if let share = value.proteinCalorieShare {
                StatCard(icon: Macro.calories.icon, tint: Macro.calories.tint, label: "Of calories from protein",
                         value: Format.percent(share), inset: 0)
                    .padding(.vertical, 8)
            }
        }
    }
}

// MARK: - Number row

/// One label number: title on the left, a right-aligned number field on the right.
private struct NumberRow: View {
    let title: String
    let unit: String?
    @Binding var text: String
    let field: LabelDraft.Field
    var focus: FocusState<LabelDraft.Field?>.Binding
    var isOptional = false

    init(
        _ title: String,
        unit: String?,
        text: Binding<String>,
        field: LabelDraft.Field,
        focus: FocusState<LabelDraft.Field?>.Binding,
        isOptional: Bool = false
    ) {
        self.title = title
        self.unit = unit
        _text = text
        self.field = field
        self.focus = focus
        self.isOptional = isOptional
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
            Spacer(minLength: 12)
            if unit == "$" {
                Text("$").foregroundStyle(.secondary)
            }
            TextField(isOptional ? "Optional" : "Needed", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused(focus, equals: field)
                .frame(maxWidth: 110)
            if let unit, unit != "$" {
                Text(unit).foregroundStyle(.secondary)
            }
        }
    }
}

#Preview("From the database") {
    NavigationStack {
        ProductScreen(product: PreviewSamples.greekYogurt)
    }
    .modelContainer(PreviewSamples.container)
}

#Preview("Entered by hand") {
    NavigationStack {
        ProductScreen(product: FoodProduct(barcode: "0012345678905", name: ""))
    }
    .modelContainer(PreviewSamples.container)
}
