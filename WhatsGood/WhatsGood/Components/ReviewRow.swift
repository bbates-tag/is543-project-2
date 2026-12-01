import SwiftUI

// A small, reusable row view. It takes plain data in and doesn't know where
// it's displayed, so the same row works in the iPhone list and iPad split view.

// MARK: - ReviewRow

struct ReviewRow: View {
    let review: Review
    /// Name shown at the top: the reviewer on a dish screen, or the dish
    /// name on "My Reviews".
    let title: String
    var subtitle: String? = nil
    var isMine = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(title).font(.subheadline.weight(.semibold))
                        if isMine {
                            Text("You")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.2), in: .capsule)
                        }
                    }
                    if let subtitle {
                        Text(subtitle).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text(review.date, format: .dateTime.month(.abbreviated).day())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            StarRatingView(rating: Double(review.rating), size: 12)
            if !review.text.isEmpty {
                Text(review.text).font(.body)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview("ReviewRow") {
    List(MockData.restaurants[1].dishes[0].reviews) { review in
        ReviewRow(review: review, title: "Priya Shah", isMine: review.userID == "u1")
    }
}
