import SwiftUI

/// Gold corners around the barcode area, with one gold scan line.
/// The line sweeps only while the camera is reading barcodes; otherwise it rests in the middle.
struct ViewfinderFrame: View {
    /// The camera is scanning right now.
    var isLive: Bool
    /// Gold on the forest panel, white over the camera.
    var color: Color = Brand.gold
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var sweeps: Bool { isLive && !reduceMotion }

    var body: some View {
        ZStack {
            ViewfinderCorners()
                .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            TimelineView(.animation(paused: !sweeps)) { timeline in
                GeometryReader { geo in
                    scanLine
                        .padding(.horizontal, 16)
                        .offset(y: lineY(height: geo.size.height, at: timeline.date))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var scanLine: some View {
        // One gold line whose ends fade out, so it reads as light, not a drawn rule.
        Capsule()
            .fill(LinearGradient(
                stops: [
                    .init(color: color.opacity(0), location: 0),
                    .init(color: color, location: 0.15),
                    .init(color: color, location: 0.85),
                    .init(color: color.opacity(0), location: 1),
                ],
                startPoint: .leading, endPoint: .trailing
            ))
            .frame(height: 2)
    }

    /// A slow ease up and down inside the corners, about 2.4 s per pass.
    private func lineY(height: CGFloat, at date: Date) -> CGFloat {
        let inset: CGFloat = 16
        guard sweeps else { return height / 2 - 1 }
        let phase = (sin(date.timeIntervalSinceReferenceDate * .pi / 2.4) + 1) / 2
        return inset + phase * (height - inset * 2 - 2)
    }
}

/// Four rounded L-shaped corners on the edges of the rect.
nonisolated struct ViewfinderCorners: Shape {
    var length: CGFloat = 28
    var radius: CGFloat = 12

    func path(in r: CGRect) -> Path {
        var p = Path()
        let corners: [(CGPoint, CGPoint, CGPoint)] = [
            (CGPoint(x: r.minX, y: r.minY + length), CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.minX + length, y: r.minY)),
            (CGPoint(x: r.maxX - length, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.minY + length)),
            (CGPoint(x: r.maxX, y: r.maxY - length), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.maxX - length, y: r.maxY)),
            (CGPoint(x: r.minX + length, y: r.maxY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY - length)),
        ]
        for (start, corner, end) in corners {
            p.move(to: start)
            p.addArc(tangent1End: corner, tangent2End: end, radius: radius)
            p.addLine(to: end)
        }
        return p
    }
}

/// A drawn barcode with its digits underneath, for the panel when there's no camera.
/// The bar widths come from the digits, so it looks like a real code without being one.
struct BarcodeArt: View {
    let digits: String
    var showsDigits = true

    private var bars: [CGFloat] {
        let numbers = digits.compactMap(\.wholeNumberValue)
        let guardBars: [CGFloat] = [1, 1, 1]
        func encode(_ group: ArraySlice<Int>) -> [CGFloat] {
            group.flatMap { d -> [CGFloat] in
                [CGFloat(1 + d % 3), CGFloat(1 + (d / 3) % 2), CGFloat(1 + d % 2), CGFloat(1 + (d + 1) % 3)]
            }
        }
        let half = numbers.count / 2
        return guardBars + encode(numbers.prefix(half)) + [1, 1, 1, 1, 1] + encode(numbers.suffix(numbers.count - half)) + guardBars
    }

    var body: some View {
        VStack(spacing: 8) {
            Canvas { context, size in
                let widths = bars
                let unit = size.width / widths.reduce(0, +)
                var x: CGFloat = 0
                for (index, width) in widths.enumerated() {
                    if index.isMultiple(of: 2) {
                        context.fill(Path(CGRect(x: x, y: 0, width: width * unit, height: size.height)), with: .color(Brand.cream))
                    }
                    x += width * unit
                }
            }
            if showsDigits {
                Text(digits)
                    .font(.caption.monospaced())
                    .tracking(1)
                    .foregroundStyle(Brand.cream.opacity(0.8))
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ZStack {
        Brand.forest
        BarcodeArt(digits: "0 689544 083016").frame(width: 176, height: 96)
        ViewfinderFrame(isLive: true).frame(width: 248, height: 144)
    }
    .frame(height: 320)
    .clipShape(.rect(cornerRadius: 20))
    .padding()
}
