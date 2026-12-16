import SwiftData
import SwiftUI

/// The first tab: a greeting, the three things you can do today, and your week so far.
/// Later the Today screen (rings, goals, streak) grows out of the "This week" card.
struct HomeScreen: View {
    @Binding var selection: AppTab
    @Query private var pantry: [PantryItem]
    @Query(sort: \SavedPlan.createdAt, order: .reverse) private var savedPlans: [SavedPlan]
    @Query private var overrides: [PriceOverride]
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = Date.now
    @State private var addingFromLabel = false
    @State private var appeared = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                        .entrance(appeared, order: 0)
                    shoppingCard
                        .entrance(appeared, order: 1)
                    HStack(alignment: .top, spacing: 12) {
                        bestBuyTile
                        addFromLabelTile
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .entrance(appeared, order: 2)
                    planTile
                        .entrance(appeared, order: 2)
                    WeekCard(week: WeekSummary.lastSevenDays(pantry, now: now))
                        .entrance(appeared, order: 3)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $addingFromLabel) {
                ProductScreen(product: FoodProduct(barcode: "", name: ""))
            }
            .onAppear { appeared = true }
            .sheet(isPresented: $showingSettings) {
                SettingsScreen(selection: $selection)
            }
            // Keep the greeting and the week right if the app sat in the background for hours.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { now = .now }
            }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 8) {
                Image("BrandMark")
                    .resizable()
                    .frame(width: 28, height: 28)
                    .clipShape(.rect(cornerRadius: 7, style: .continuous))
                    .accessibilityHidden(true)
                Text("CartCoach")
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text(now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Settings")
                .padding(.trailing, -12)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(Greeting.text(at: now))
                    .font(.system(size: 34, weight: .medium))
                    .tracking(-0.4)
                    .accessibilityAddTraits(.isHeader)
                Text("What's the plan today?")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Choices

    /// The main choice, in the scan screen's forest and gold.
    private var shoppingCard: some View {
        Button {
            selection = .scan
        } label: {
            // With large text, the drawing gives way so the words never get cut.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 16) {
                    shoppingText
                    Spacer(minLength: 0)
                    shoppingArt
                }
                shoppingText
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 176, alignment: .leading)
            .background(Brand.forest, in: .rect(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(PressableStyle())
    }

    private var shoppingText: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Shopping now")
                .font(.title2.weight(.medium))
                .foregroundStyle(Brand.cream)
            Text("Scan a product to grade it")
                .font(.subheadline)
                .foregroundStyle(Brand.cream.opacity(0.75))
                .padding(.top, 4)
            Spacer(minLength: 20)
            Label("Start scanning", systemImage: "arrow.right")
                .labelStyle(TrailingIconLabelStyle())
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Brand.forest)
                .padding(.horizontal, 16)
                .frame(minHeight: 36)
                .background(Brand.gold, in: .capsule)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var shoppingArt: some View {
        ZStack {
            BarcodeArt(digits: "0689544083016", showsDigits: false)
                .frame(width: 72, height: 48)
            ViewfinderFrame(isLive: false)
                .frame(width: 112, height: 84)
        }
        .accessibilityHidden(true)
    }

    private var bestBuyTile: some View {
        let best = PantryItem.bestBuy(in: pantry)
        return Button {
            selection = .pantry
        } label: {
            Tile {
                if let best {
                    GradeBadge(grade: best.value.grade)
                } else {
                    TileIcon(systemImage: "cart")
                }
            } content: {
                Text("Best buys")
                    .font(.body.weight(.medium))
                if let best, let perDollar = best.value.gramsPerDollar {
                    Text("\(Format.wholeNumber(perDollar)) g per $1")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.primary)
                    Text(best.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Nothing bought yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(PressableStyle())
    }

    private var planTile: some View {
        Button {
            selection = .plan
        } label: {
            HStack(spacing: 12) {
                TileIcon(systemImage: "calendar")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Plan my week")
                        .font(.body.weight(.medium))
                    Text(planSummary)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.tertiary)
            }
            .multilineTextAlignment(.leading)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
    }

    /// "This week's plan · $38.20 · 152 g a day", or an invitation when there's no plan.
    private var planSummary: String {
        guard let plan = savedPlans.first?.plan else { return "Pick a budget, get a week of meals" }
        let totals = ShoppingList.totals(for: plan, prices: PriceBook(overrides))
        return "This week's plan · \(Format.money(totals.listTotal)) · \(Format.wholeNumber(totals.proteinPerDay)) g a day"
    }

    private var addFromLabelTile: some View {
        Button {
            addingFromLabel = true
        } label: {
            Tile {
                TileIcon(systemImage: "text.viewfinder")
            } content: {
                Text("Add from a label")
                    .font(.body.weight(.medium))
                Text("No barcode? Snap the label")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(PressableStyle())
    }
}

/// The tabs, so Home can switch to the others.
enum AppTab: Hashable {
    case home, scan, plan, pantry
}

// MARK: - Pieces

/// A square-ish choice: a mark at the top, words at the bottom.
private struct Tile<Mark: View, Content: View>: View {
    @ViewBuilder var mark: Mark
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            mark
            Spacer(minLength: 20)
            VStack(alignment: .leading, spacing: 2) {
                content
            }
        }
        .multilineTextAlignment(.leading)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 148, maxHeight: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20, style: .continuous))
        .contentShape(.rect)
    }
}

/// A line icon in a soft accent circle, the same size as a small grade badge.
private struct TileIcon: View {
    let systemImage: String

    var body: some View {
        Image(systemName: systemImage)
            .font(.body.weight(.medium))
            .foregroundStyle(.tint)
            .frame(width: 36, height: 36)
            .background(Color.accentColor.opacity(0.12), in: .circle)
            .accessibilityHidden(true)
    }
}

/// Spent, protein and protein per dollar over the last seven days.
private struct WeekCard: View {
    let week: WeekSummary
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("This week")
                    .font(.body.weight(.medium))
                Spacer()
                Text("Last 7 days")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)
            if week.itemCount == 0 {
                Text("Tap Bought it on a product and your week adds up here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .statCard(cornerRadius: 16)
            } else {
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    StatCard(icon: "dollarsign", tint: Brand.gold, label: "Spent",
                             value: Format.money(week.spent), vertical: !typeSize.isAccessibilitySize)
                        .statCard(cornerRadius: 16)
                    StatCard(icon: Macro.protein.icon, tint: Macro.protein.tint, label: "Protein",
                             value: "\(Format.wholeNumber(week.protein)) g", vertical: !typeSize.isAccessibilitySize)
                        .statCard(cornerRadius: 16)
                    StatCard(icon: "cart.fill", tint: Macro.protein.tint, label: "Per $1",
                             value: week.gramsPerDollar.map { "\(Format.wholeNumber($0)) g" } ?? "–", vertical: !typeSize.isAccessibilitySize)
                        .statCard(cornerRadius: 16)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}

/// Dims and presses in a little while touched.
private struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(Motion.feedback, value: configuration.isPressed)
    }
}

#Preview {
    HomeScreen(selection: .constant(.home))
        .modelContainer(PreviewSamples.container)
}
