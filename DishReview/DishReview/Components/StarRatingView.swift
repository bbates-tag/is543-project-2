import SwiftUI

/// Shows 0–5 stars. It works two ways:
///
/// - Display only:  `StarRatingView(rating: 4.3)` — draws full/half/empty stars.
/// - Editable:      `StarRatingView(selection: $rating)` — tap a star to set it.
///
/// The editable version takes a `Binding<Int>`. A Binding is a two-way
/// connection to a value that lives somewhere else (here, the form's
/// `@State`). When the user taps a star we write through the binding, and
/// the owner's `@State` changes, which redraws both views.
struct StarRatingView: View {
    var rating: Double
    var selection: Binding<Int>?
    var size: CGFloat = 14
    var maxRating = 5

    /// Read-only stars.
    init(rating: Double, size: CGFloat = 14) {
        self.rating = rating
        self.selection = nil
        self.size = size
    }

    /// Tappable stars bound to an Int (1...5).
    init(selection: Binding<Int>, size: CGFloat = 32) {
        self.rating = Double(selection.wrappedValue)
        self.selection = selection
        self.size = size
    }

    var body: some View {
        HStack(spacing: size * 0.15) {
            ForEach(1...maxRating, id: \.self) { star in
                if let selection {
                    Button {
                        selection.wrappedValue = star
                    } label: {
                        starImage(for: star, value: Double(selection.wrappedValue))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(star) star\(star == 1 ? "" : "s")")
                } else {
                    starImage(for: star, value: rating)
                }
            }
        }
        // Read-only stars are announced as one element by VoiceOver.
        .accessibilityElement(children: selection == nil ? .ignore : .contain)
        .accessibilityLabel(selection == nil ? "\(rating.formatted(.number.precision(.fractionLength(1)))) out of 5 stars" : "Rating")
    }

    private func starImage(for star: Int, value: Double) -> some View {
        let name: String
        if value >= Double(star) {
            name = "star.fill"
        } else if value >= Double(star) - 0.5 {
            name = "star.leadinghalf.filled"
        } else {
            name = "star"
        }
        return Image(systemName: name)
            .font(.system(size: size))
            .foregroundStyle(.yellow)
    }
}

#Preview("Display") {
    VStack(alignment: .leading, spacing: 12) {
        StarRatingView(rating: 5)
        StarRatingView(rating: 4.5)
        StarRatingView(rating: 3.2, size: 24)
        StarRatingView(rating: 0)
    }
    .padding()
}

#Preview("Editable") {
    // `@Previewable` lets a preview own @State, so the stars are tappable.
    @Previewable @State var rating = 3
    VStack {
        StarRatingView(selection: $rating)
        Text("Selected: \(rating)")
    }
    .padding()
}
