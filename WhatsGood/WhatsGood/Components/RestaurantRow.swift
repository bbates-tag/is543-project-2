import SwiftUI

// A small, reusable row view. It takes plain data in and doesn't know where
// it's displayed, so the same row works in the iPhone list and iPad split view.

// MARK: - RestaurantRow

struct RestaurantRow: View {
    let restaurant: Restaurant

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: restaurant.symbol)
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Color.accentColor.gradient, in: .rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 3) {
                Text(restaurant.name)
                    .font(.headline)
                Text("\(restaurant.cuisine) · \(restaurant.priceText)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let top = restaurant.topDish {
                    Label("Top: \(top.name)", systemImage: "trophy.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            Label(restaurant.distanceText, systemImage: "location.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
        }
        .padding(.vertical, 4)
    }
}

#Preview("RestaurantRow") {
    List(MockData.restaurants) { RestaurantRow(restaurant: $0) }
}
