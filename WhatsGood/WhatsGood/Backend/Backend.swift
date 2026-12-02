import Foundation
import Supabase

/// Reads the Supabase URL and publishable key from `Secrets.plist`.
///
/// `Secrets.plist` lives next to the Swift files, is gitignored, and is
/// copied into the app bundle automatically. See `Secrets.example.plist`.
/// Only the publishable key (`sb_publishable_...`, formerly the "anon" key)
/// is ever in the app — row level security in the database decides what each
/// signed-in user may do. The secret / service_role key never goes here.
enum SupabaseConfig {
    static func load(from bundle: Bundle = .main) -> (url: URL, publishableKey: String)? {
        guard let fileURL = bundle.url(forResource: "Secrets", withExtension: "plist"),
              let data = try? Data(contentsOf: fileURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let urlString = plist["SUPABASE_URL"] as? String,
              !urlString.contains("YOUR-PROJECT-REF"),
              // Keep only https://<ref>.supabase.co, even if a path like
              // /rest/v1/ was pasted in by mistake.
              let parsed = URLComponents(string: urlString.trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = parsed.scheme, let host = parsed.host,
              let url = URL(string: "\(scheme)://\(host)"),
              // Accept the old key name too, so either works.
              let key = (plist["SUPABASE_PUBLISHABLE_KEY"] ?? plist["SUPABASE_ANON_KEY"]) as? String,
              !key.isEmpty, !key.hasPrefix("YOUR-")
        else { return nil }
        return (url, key.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

/// Owns the one shared `SupabaseClient` and the small service types that
/// talk to each table. Views never call Supabase directly; they go through
/// `AppState`, which calls these services.
struct Backend {
    let client: SupabaseClient
    let auth: AuthService
    let restaurants: RestaurantService
    let dishes: DishService
    let reviews: ReviewService
    let profiles: ProfileService
    let reports: ReportService
    let places = PlaceSearchService()

    init(client: SupabaseClient) {
        self.client = client
        auth = AuthService(client: client)
        restaurants = RestaurantService(client: client)
        dishes = DishService(client: client)
        reviews = ReviewService(client: client)
        profiles = ProfileService(client: client)
        reports = ReportService(client: client)
    }

    /// The shared instance, or `nil` if `Secrets.plist` is missing or still
    /// has placeholder values. `static let` is created once, lazily.
    static let shared: Backend? = {
        guard let config = SupabaseConfig.load() else { return nil }
        return Backend(client: SupabaseClient(supabaseURL: config.url, supabaseKey: config.publishableKey))
    }()
}

/// Turns a thrown error into a sentence a user can act on.
func friendlyMessage(for error: Error) -> String {
    if let error = error as? PostgrestError {
        switch error.code {
        case "P0001" where error.message.hasPrefix("rate_limit: "):
            // Raised by the daily-limit trigger; the rest is user-facing.
            return String(error.message.dropFirst("rate_limit: ".count))
        case "23505": // unique_violation
            if error.message.contains("reports_one_per") {
                return "You've already reported this. Thanks!"
            }
            if error.message.contains("dishes_restaurant_name_key") {
                return "That restaurant already has a dish with this name. Review the existing one instead."
            }
            if error.message.contains("reviews_dish_id_user_id_key") {
                return "You've already reviewed this dish. Edit your review instead."
            }
            return "That already exists."
        case "23514": // check_violation
            return "Some of the values aren't allowed. Check the lengths and try again."
        case "42501": // insufficient_privilege (RLS said no)
            return "You can only change things you created."
        default:
            return error.message
        }
    }
    if let error = error as? AuthError {
        return error.message
    }
    if let error = error as? URLError {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost:
            return "You're offline. Check your connection and try again."
        case .timedOut:
            return "The server took too long to answer. Try again."
        default:
            return error.localizedDescription
        }
    }
    return error.localizedDescription
}
