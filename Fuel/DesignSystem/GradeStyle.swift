import SwiftUI

extension ValueGrade {
    /// One color per grade, dark enough for white letters on top.
    var color: Color {
        switch self {
        case .a: Color(red: 0.18, green: 0.42, blue: 0.31)  // forest green
        case .b: Color(red: 0.31, green: 0.48, blue: 0.18)  // leaf green
        case .c: Color(red: 0.60, green: 0.45, blue: 0.07)  // mustard
        case .d: Color(red: 0.70, green: 0.35, blue: 0.15)  // burnt orange
        case .f: Color(red: 0.66, green: 0.22, blue: 0.17)  // brick red
        }
    }
}

/// The round A–F badge used on product cards and pantry rows.
struct GradeBadge: View {
    enum Size {
        case small, large

        var diameter: CGFloat { self == .small ? 36 : 72 }
        var font: Font { self == .small ? .headline : .largeTitle }
    }

    let grade: ValueGrade?
    var size: Size = .small

    var body: some View {
        Text(grade?.rawValue ?? "?")
            .font(size.font.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: size.diameter, height: size.diameter)
            .background(grade?.color ?? Color.secondary.opacity(0.4), in: .circle)
            .accessibilityElement()
            .accessibilityLabel(grade.map { "Grade \($0.rawValue), \($0.verdict)" } ?? "No grade yet")
    }
}

#Preview {
    HStack {
        ForEach(ValueGrade.allCases, id: \.self) { GradeBadge(grade: $0) }
        GradeBadge(grade: nil)
    }
    .padding()
}
