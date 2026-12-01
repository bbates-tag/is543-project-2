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
                Text("#\(rank)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(rank == 1 ? .orange : .secondary)
                    .frame(width: 32, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(dish.name).font(.headline)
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

#Preview("DishRow") {
    List(Array(MockData.restaurants[0].dishesByRating.enumerated()), id: \.element.id) { index, dish in
        DishRow(dish: dish, rank: index + 1)
    }
}
