import SwiftUI

/// Three short pages before the first scan: a food photo fading into white, a title, three tips, and Next.
struct ScanTips: View {
    let onDone: () -> Void
    @State private var page = 0

    private struct Page {
        let photo: String
        let title: String
        let tips: [(icon: String, text: String)]
    }

    private let pages: [Page] = [
        Page(photo: "canned-tuna", title: "Get the best scan", tips: [
            ("barcode.viewfinder", "Hold the barcode flat and still"),
            ("sun.max", "Use good light"),
            ("arrow.up.left.and.arrow.down.right", "Fill the corners with the barcode"),
        ]),
        Page(photo: "greek-yogurt", title: "See the value", tips: [
            ("dumbbell", "We grade protein per dollar"),
            ("chart.bar", "Higher grades get more protein for your money"),
            ("cart.badge.plus", "Tap Bought it to track your spending"),
        ]),
        Page(photo: "peanut-butter", title: "No barcode?", tips: [
            ("list.bullet.rectangle.portrait", "Snap the nutrition label"),
            ("keyboard", "Or type the numbers in"),
            ("pencil", "Fix anything we read wrong"),
        ]),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { index in
                    pageView(pages[index]).tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            PageDots(count: pages.count, current: page)
                .padding(.vertical, 20)
            Button(page == pages.count - 1 ? "Scan now" : "Next") {
                if page == pages.count - 1 {
                    onDone()
                } else {
                    withAnimation(Motion.enter) { page += 1 }
                }
            }
            .buttonStyle(InkButtonStyle())
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .background(Color(.systemBackground))
        .fontDesign(.default)
    }

    private func pageView(_ page: Page) -> some View {
        VStack(spacing: 24) {
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: 340)
                .overlay {
                    Image(FoodPhotos.name(page.photo))
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .overlay(alignment: .bottom) {
                    LinearGradient(colors: [Color(.systemBackground).opacity(0), Color(.systemBackground)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: 120)
                }
                .overlay(alignment: .bottomTrailing) {
                    if let credit = FoodPhotos.credit(page.photo) {
                        Text(credit)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(8)
                    }
                }
                .accessibilityHidden(true)
            Text(page.title)
                .font(.title.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 20) {
                ForEach(page.tips, id: \.text) { tip in
                    HStack(spacing: 16) {
                        Image(systemName: tip.icon)
                            .font(.title3)
                            .frame(width: 28)
                            .accessibilityHidden(true)
                        Text(tip.text)
                            .font(.body)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            Spacer(minLength: 0)
        }
    }
}

#Preview {
    ScanTips {}
}
