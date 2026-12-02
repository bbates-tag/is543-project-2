import Foundation
import Supabase

// Small service types, one per table. Each one is a thin wrapper around the
// shared SupabaseClient: it builds a query, awaits it, and decodes the JSON
// into our Codable models. They hold no state, so they're plain structs.
//
// Every call is `async throws`: the caller `await`s it (the app keeps
// running while the network request is in flight) and handles the error.

// MARK: - Auth

struct AuthService {
    let client: SupabaseClient

    /// Creates the account. The display name goes into the user's metadata;
    /// the `on_auth_user_created` trigger copies it into `profiles`.
    /// Returns `false` when Supabase wants the email confirmed first (no
    /// session yet), `true` when the user is signed in right away.
    func signUp(email: String, password: String, displayName: String) async throws -> Bool {
        let response = try await client.auth.signUp(
            email: email,
            password: password,
            data: ["display_name": .string(displayName)]
        )
        return response.session != nil
    }

    func signIn(email: String, password: String) async throws {
        try await client.auth.signIn(email: email, password: password)
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }
}

// MARK: - Restaurants
//
// Only places someone has added a dish to are stored. The rest come live
// from Apple Maps (PlaceSearchService).

struct RestaurantService {
    let client: SupabaseClient

    /// Every saved restaurant (each one has, or had, at least one dish).
    func fetchAll() async throws -> [Restaurant] {
        try await client
            .from("restaurants")
            .select()
            .order("name")
            .execute()
            .value
    }

    /// Saves an Apple Maps place and returns the stored row. If someone else
    /// saved the same place first, the unique `apple_place_id` makes the
    /// insert a no-op ("ignore duplicates") and we just read their row.
    func save(_ restaurant: Restaurant) async throws -> Restaurant {
        try await client
            .from("restaurants")
            .upsert(RestaurantDraft(restaurant), onConflict: "apple_place_id",
                    returning: .minimal, ignoreDuplicates: true)
            .execute()
        return try await client
            .from("restaurants")
            .select()
            .eq("apple_place_id", value: restaurant.id)
            .single()
            .execute()
            .value
    }
}

// MARK: - Dishes

struct DishService {
    let client: SupabaseClient

    /// Reads from the `dish_ratings` view so every dish arrives with its
    /// average rating and review count already computed by Postgres.
    func fetchAll() async throws -> [Dish] {
        try await client
            .from("dish_ratings")
            .select()
            .execute()
            .value
    }

    func fetch(id: String) async throws -> Dish {
        try await client
            .from("dish_ratings")
            .select()
            .eq("id", value: id)
            .single()
            .execute()
            .value
    }

    /// Inserts a dish and returns its new id. `created_by` is filled in by
    /// the database with the caller's id.
    func create(_ draft: DishDraft) async throws -> String {
        let inserted: IDOnly = try await client
            .from("dishes")
            .insert(draft)
            .select("id")
            .single()
            .execute()
            .value
        return inserted.id
    }

    func update(id: String, with draft: DishDraft.Update) async throws {
        try await client
            .from("dishes")
            .update(draft)
            .eq("id", value: id)
            .execute()
    }

    func delete(id: String) async throws {
        try await client
            .from("dishes")
            .delete()
            .eq("id", value: id)
            .execute()
    }

    /// Dishes at this restaurant with a similar name ("Birria Taco" vs
    /// "birria tacos"), via the `similar_dishes` database function.
    func similar(restaurantID: String, name: String) async throws -> [SimilarDish] {
        try await client
            .rpc("similar_dishes", params: ["p_restaurant_id": restaurantID, "p_name": name])
            .execute()
            .value
    }
}

// MARK: - Reports

struct ReportService {
    let client: SupabaseClient

    func report(_ draft: ReportDraft) async throws {
        try await client
            .from("reports")
            .insert(draft)
            .execute()
    }
}

// MARK: - Reviews

struct ReviewService {
    let client: SupabaseClient

    /// `author:profiles(display_name)` asks PostgREST to follow the
    /// reviews.user_id -> profiles.id foreign key and nest the reviewer's
    /// name in each row under the key "author".
    private static let columns = "*, author:profiles(display_name)"

    func fetch(dishID: String) async throws -> [Review] {
        try await client
            .from("reviews")
            .select(Self.columns)
            .eq("dish_id", value: dishID)
            .order("updated_at", ascending: false)
            .execute()
            .value
    }

    func fetch(userID: String) async throws -> [Review] {
        try await client
            .from("reviews")
            .select(Self.columns)
            .eq("user_id", value: userID)
            .order("updated_at", ascending: false)
            .execute()
            .value
    }

    func create(_ draft: ReviewDraft) async throws {
        try await client
            .from("reviews")
            .insert(draft)
            .execute()
    }

    func update(id: String, rating: Int, comment: String) async throws {
        try await client
            .from("reviews")
            .update(ReviewDraft.Update(rating: rating, comment: comment))
            .eq("id", value: id)
            .execute()
    }

    func delete(id: String) async throws {
        try await client
            .from("reviews")
            .delete()
            .eq("id", value: id)
            .execute()
    }
}

// MARK: - Profiles

struct ProfileService {
    let client: SupabaseClient

    func fetch(id: String) async throws -> Profile {
        try await client
            .from("profiles")
            .select()
            .eq("id", value: id)
            .single()
            .execute()
            .value
    }

    func updateDisplayName(id: String, to name: String) async throws {
        try await client
            .from("profiles")
            .update(ProfileUpdate(displayName: name))
            .eq("id", value: id)
            .execute()
    }

    /// Calls the `delete-account` Edge Function with the current session's
    /// token. The function verifies the token and deletes this user with the
    /// service role key, which only exists on the server.
    func deleteAccount() async throws {
        let session = try await client.auth.session
        try await client.functions.invoke(
            "delete-account",
            options: FunctionInvokeOptions(
                method: .post,
                headers: ["Authorization": "Bearer \(session.accessToken)"]
            )
        )
    }
}

/// Decodes `{ "id": "..." }` from an insert that returns only the id.
private struct IDOnly: Decodable {
    let id: String
}
