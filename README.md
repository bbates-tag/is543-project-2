# What's Good?

A SwiftUI app for iPhone and iPad. Find real restaurants near you (live from Apple Maps), sorted by how close they are, then review specific dishes so other people know what's good on the menu. A dish is "good" based on its average star rating.

BYU IS 543, Project 2 (Option 2: your own app).

| | |
|---|---|
| **Hosting platform** | [Supabase](https://supabase.com) (hosted Postgres, Auth, REST API, Edge Functions) |
| **Deploy URL (API)** | https://shwdsqwtpsegqekmdnwp.supabase.co |
| **Edge Function** | https://shwdsqwtpsegqekmdnwp.supabase.co/functions/v1/delete-account |
| **Client** | Swift / SwiftUI, iOS 17+, [supabase-swift](https://github.com/supabase/supabase-swift) 2.x |
| **Spec** | [SPEC.md](SPEC.md) |
| **Demo script** | [DEMO.md](DEMO.md) |

The backend is the hosted Supabase project; there is no server to run locally. The iOS app talks to it over HTTPS, so it works the same in the simulator and on a real phone.

## Repository layout

```
WhatsGood/                  Xcode project (the app)
  WhatsGood/
    Backend/                 SupabaseClient + service types (Auth, Restaurant, Dish, Review, Profile) + Apple Maps search
    Models/                  Codable models, AppState (@Observable), LocationManager
    Views/                   SwiftUI screens (iPhone tabs + iPad split view)
    Components/              Reusable rows and the star rating view
    Secrets.plist            YOUR keys — gitignored, you create it
  Secrets.example.plist      Template for Secrets.plist (placeholders only)
supabase/
  migrations/                Schema: tables, constraints, RLS, rating view, profile trigger
  seed.sql                   Empty on purpose: restaurants come from Apple Maps
  functions/delete-account/  Edge Function that deletes the caller's account
  config.toml                Supabase CLI config
docs/                        Earlier homework (HW 8 spec, ERD, storyboard)
```

## Environment variables and secrets

| Name | Where it lives | Value |
|---|---|---|
| `SUPABASE_URL` | `WhatsGood/WhatsGood/Secrets.plist` | `https://<YOUR-PROJECT-REF>.supabase.co` |
| `SUPABASE_PUBLISHABLE_KEY` | `WhatsGood/WhatsGood/Secrets.plist` | `<YOUR-PUBLISHABLE-KEY>` (`sb_publishable_…`, the replacement for the legacy "anon" key) |
| `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` | Edge Function runtime only | Provided automatically by Supabase. **Never** put the secret / service role key in the app or in git. |

The publishable key is safe to ship in an app: every table has row level security, so it can only do what the policies allow for the signed-in user. `Secrets.plist` is listed in `.gitignore`.

## Run it locally

### 1. Backend (one time)

1. Create a Supabase project at <https://supabase.com/dashboard>.
2. Install the CLI and link this folder to the project:
   ```bash
   brew install supabase/tap/supabase
   supabase login
   supabase link --project-ref <YOUR-PROJECT-REF>
   ```
3. Create the schema and deploy the function:
   ```bash
   supabase db push --remote
   supabase functions deploy delete-account
   ```
   No CLI? Paste each file in `supabase/migrations/` (in name order) into **SQL Editor → New query → Run** in the dashboard. The Edge Function can also be created in the dashboard (**Edge Functions → Deploy a new function → Via Editor**, name it `delete-account`, paste `supabase/functions/delete-account/index.ts`).
4. In **Authentication → Sign In / Providers**, make sure **Email** is enabled. For an easy demo, turn **Confirm email** off.

### 2. iOS app

1. Copy the secrets template and fill in the two values from **Project Settings → API Keys** (Project URL `https://<ref>.supabase.co`, without `/rest/v1/`, and the **publishable** key):
   ```bash
   cp WhatsGood/Secrets.example.plist WhatsGood/WhatsGood/Secrets.plist
   ```
2. Open `WhatsGood/WhatsGood.xcodeproj` in Xcode 16 or later. The `supabase-swift` package resolves automatically.
3. Pick an iPhone or iPad simulator and press **Run** (⌘R).
4. On a real iPhone: select your team under **Signing & Capabilities**, plug in the phone, enable Developer Mode, run, then trust the developer certificate in **Settings → General → VPN & Device Management**.

If `Secrets.plist` is missing or still has placeholders, the app shows a "Supabase isn't configured" screen instead of crashing.

### Build from the command line

```bash
xcodebuild -project WhatsGood/WhatsGood.xcodeproj -scheme WhatsGood -destination 'platform=iOS Simulator,name=iPhone 17' build
```

## Features

- Email/password sign up, sign in, sign out; the session is restored on launch.
- Real restaurants from Apple Maps (MapKit `MKLocalSearch`, no API key needed), sorted by distance from you (CoreLocation), with a 1/5/10/25 mi filter and search by name or food ("ramen"). If location is denied, the search centers on BYU campus.
- A restaurant is saved to the database the first time someone adds a dish there, keyed by its Apple Maps place ID.
- Anti-troll safeguards: daily limits, must be at the restaurant to add a dish, report-and-hide, "Unconfirmed" dishes, "Did you mean…?" duplicate check, and ranking by a weighted average with a 3-review minimum. See [SPEC.md](SPEC.md#safeguards-against-trolls-and-fake-content).
- Dishes per restaurant, best average rating first. Add a dish; edit or delete dishes you created.
- One review per dish: 1–5 stars and optional text. Edit or delete your own review; the dish's average and count are recomputed by Postgres (`dish_ratings` view).
- Profile: change your display name, see your reviews, delete your account (Edge Function).
- iPhone: tab bar with a navigation stack per tab. iPad: three-column split view.

## Notes

- `supabase/schema.sql` and `docs/` are the HW 8 design. Project 2 implements its model in `supabase/migrations/` (MapKit restaurants, no photos); see [SPEC.md](SPEC.md).
- In the iOS Simulator, set a location near your restaurants (Xcode scheme → Run → Options → Default Location → `WhatsGood/BYU.gpx`, or Simulator → Features → Location). The simulator otherwise defaults to Cupertino, CA.
