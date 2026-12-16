import SwiftData
import SwiftUI

/// Shows how much protein a product gives per dollar, lets the user correct
/// the label numbers, and saves it to the pantry with "Bought it".
struct ProductScreen: View {
    let product: FoodProduct

    @State private var draft: LabelDraft
    @State private var didSave = false
    @FocusState private var focusedField: LabelDraft.Field?
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \PantryItem.boughtAt, order: .reverse) private var pantry: [PantryItem]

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
                NumberRow("Price", unit: "$", text: $draft.price, field: .price, focus: $focusedField)
                NumberRow("Protein per serving", unit: "g", text: $draft.proteinPerServing, field: .protein, focus: $focusedField)
                NumberRow("Servings per container", unit: nil, text: $draft.servingsPerPackage, field: .servings, focus: $focusedField)
                NumberRow("Calories per serving", unit: nil, text: $draft.caloriesPerServing, field: .calories, focus: $focusedField, isOptional: true)
            } header: {
                Text("From the label")
            } footer: {
                labelFooter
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
        .onAppear {
            focusedField = isNewProduct ? .name : .price
        }
    }

    // MARK: Pieces

    private var labelFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(draft.warnings, id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
            if isNewProduct {
                Text("Copy the numbers from the Nutrition Facts label.")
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

    /// Up to three things already in the pantry that beat this product, one per barcode.
    private var betterBuys: [PantryItem] {
        guard let current = draft.value?.gramsPerDollar else { return [] }
        var seen: Set<String> = [product.barcode]
        return pantry
            .filter { seen.insert($0.barcode).inserted }
            .filter { ($0.value.gramsPerDollar ?? 0) > current }
            .sorted { ($0.value.gramsPerDollar ?? 0) > ($1.value.gramsPerDollar ?? 0) }
            .prefix(3)
            .map { $0 }
    }

    private func save() {
        guard let value = draft.value, draft.canSave else { return }
        var saved = product
        saved.name = draft.trimmedName
        modelContext.insert(PantryItem(product: saved, value: value))
        focusedField = nil
        didSave = true

        Task {
            try? await Task.sleep(for: .milliseconds(700))
            dismiss()
        }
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
        HStack(spacing: 16) {
            GradeBadge(grade: value?.grade, size: .large)

            VStack(alignment: .leading, spacing: 4) {
                if let value, let gramsPerDollar = value.gramsPerDollar, let grade = value.grade {
                    Text("\(Format.wholeNumber(gramsPerDollar)) g protein per $1")
                        .font(.title3.weight(.semibold))
                    Text(grade.verdict)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(grade.color)
                    Text(details(for: value))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Add the price")
                        .font(.title3.weight(.semibold))
                    Text("Enter the price, protein and servings to see how much protein each dollar buys.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    private func details(for value: ProteinValue) -> String {
        var parts: [String] = []
        if let meal = value.costPerMeal {
            parts.append("\(Format.money(meal)) per \(Format.wholeNumber(ProteinValue.mealProtein)) g of protein")
        }
        parts.append("\(Format.grams(value.totalProtein)) in the container")
        if let share = value.proteinCalorieShare {
            parts.append("\(Format.percent(share)) of calories from protein")
        }
        return parts.joined(separator: "\n")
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
