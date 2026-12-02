import SwiftUI

// A small, reusable row view. It takes plain data in and doesn't know where
// it's displayed, so the same row works in the iPhone list and iPad split view.

// MARK: - DishRow

struct DishRow: View {
    let dish: Dish
    /// Optional "#1" style badge when shown in a ranked list.
    var rank: Int? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let rank {
                Group {
                    if dish.isRanked {
                        Text("#\(rank)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(rank == 1 ? .orange : .secondary)
                    } else {
                        // Not enough reviews to rank fairly yet.
                        Text("New")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 36, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(dish.name).font(.headline)
                    if !dish.confirmed {
                        UnconfirmedBadge()
                    }
                }
                if !dish.details.isEmpty {
                    Text(dish.details)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                HStack(spacing: 6) {
                    StarRatingView(rating: dish.averageRating, size: 12)
                    if dish.reviewCount == 0 {
                        Text("No reviews yet")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(dish.averageRating, format: .number.precision(.fractionLength(1)))
                            .font(.caption.weight(.semibold))
                        Text("(\(dish.reviewCount))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer(minLength: 4)
            Text(dish.formattedPrice)
                .font(.subheadline.weight(.medium))
        }
        .padding(.vertical, 4)
    }
}

/// Gray "Unconfirmed" tag: nobody but the creator has reviewed the dish yet.
struct UnconfirmedBadge: View {
    var body: some View {
        Text("Unconfirmed")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Color(.systemFill), in: .capsule)
            .accessibilityLabel("Unconfirmed: not yet reviewed by anyone but its creator")
    }
}

#Preview("DishRow") {
    List(Array(MockData.restaurants[0].dishesByRating.enumerated()), id: \.element.id) { index, dish in
        DishRow(dish: dish, rank: index + 1)
    }
}
