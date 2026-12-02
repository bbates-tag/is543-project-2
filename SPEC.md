# What's Good? — Project 2 Spec

## Problem

Restaurant reviews rate the whole restaurant. A 4.5-star place can still serve a bad dish, and a 3-star place can have one great plate. When you're deciding what to order, you have to dig through long reviews hoping someone mentioned a specific dish.

What's Good? rates **dishes**, not restaurants. Each dish has its own star average, so the best things on a menu rise to the top.

## Users

- **The diner deciding what to eat.** Near a restaurant (or choosing between a few) and wants to know which dishes are good before ordering.
- **The contributor who just ate.** Wants to add the dish if it's missing and leave a quick star rating in a few seconds.

Both are the same kind of signed-in account. There are no admin or restaurant-owner roles. Sign-in is required for everything, so every request has a known user and row level security can check ownership.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| **Profile** | id (= auth user id), display_name, created_at | One per auth user, created by a trigger on sign-up. |
| **Restaurant** | id, apple_place_id, name, address, cuisine, price_level (optional), latitude, longitude | A real place from Apple Maps. Saved the first time someone adds a dish there; `apple_place_id` is unique. |
| **Dish** | id, restaurant_id, created_by, name, description, price (optional), created_at, updated_at | Belongs to a restaurant. Name unique per restaurant (ignoring case). |
| **Review** | id, dish_id, user_id, rating (1–5), comment (optional), created_at, updated_at | One per user per dish (unique constraint). |
| **dish_ratings** (view) | every dish column + avg_rating, review_count | Computed by Postgres; the app never stores an average itself. |

Relationships: a restaurant has many dishes; a dish has many reviews; a profile creates many dishes and writes many reviews. Deleting a user cascades to their profile and reviews; their dishes stay with `created_by = NULL` so other people's reviews aren't lost.

## CRUD flows

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| Profile | Automatic at sign-up (trigger copies the display name from sign-up metadata) | Any signed-in user (display names next to reviews) | Owner: change display name on the Profile screen | Owner: **Delete Account** → `delete-account` Edge Function |
| Restaurant | Automatic: saved when the first dish is added to an Apple Maps place | Explore list (live Apple Maps search + saved places), sorted by distance | — | — |
| Dish | Any signed-in user: **Add Dish** on a restaurant | Restaurant screen (best rated first), dish screen | Creator only: dish screen → ⋯ → Edit Dish | Creator only: dish screen → ⋯ → Delete Dish (its reviews go with it) |
| Review | Any signed-in user, once per dish: **Write a Review** | Dish screen (all reviews + average + breakdown), My Reviews | Author only: **Edit Your Review** | Author only: in the review form, or swipe on My Reviews |

### Who may do what (enforced in the database)

The app hides edit/delete controls on content you don't own, but the real rule is in Postgres row level security:

- `dishes`: insert requires `created_by = auth.uid()` (filled in by default); update/delete require `created_by = auth.uid()`.
- `reviews`: insert/update/delete require `user_id = auth.uid()`.
- `profiles`: update requires `id = auth.uid()`.
- `restaurants`: select, and insert (any signed-in user, when adding the first dish). No update or delete.
- Column-level grants stop the app from writing ids, owners or timestamps at all.

### Delete account

The app calls the `delete-account` Edge Function with the user's session token. The function verifies the token with Supabase Auth, then deletes that user with the service role key (which only exists on the server). Foreign keys clean up the rest.

## Safeguards against trolls and fake content

| Safeguard | How it works | Enforced by |
|---|---|---|
| Daily limits | At most 10 new dishes and 30 new reviews per user per 24 hours | Database trigger (a modified app can't skip it) |
| Proof of presence | You must be within 0.5 mi of a restaurant to add a dish there | App only (the server can't verify GPS) |
| Reports | Report a dish or review (spam, offensive, fake, other). 3+ reports hide it from everyone but its author; reviews of a hidden dish are hidden too | `reports` table + row level security |
| Unconfirmed dishes | A dish shows "Unconfirmed" until someone other than its creator reviews it | `dish_ratings.confirmed` |
| Duplicate check | Adding "birria taco" when "Birria Tacos" exists asks "Did you mean…?" | `similar_dishes()` with Postgres trigram similarity |
| Weighted ranking | Dishes are ranked by a Bayesian average (3 virtual reviews at the overall mean), so one 5-star review can't top a list | `dish_ratings.weighted_rating` |
| Minimum reviews to rank | Dishes with fewer than 3 reviews show "New" instead of a rank number | App |

Known limits: someone with 3 accounts can hide content (no admin review yet), and the daily limit can be reset by deleting and re-adding. Email confirmation and Sign in with Apple would make extra accounts harder to create.

## Hosting choice

**Supabase**, hosted on the public internet at https://shwdsqwtpsegqekmdnwp.supabase.co.

Why:
- **No server to write or deploy.** Supabase gives a hosted Postgres database with an auto-generated REST API, so CRUD is just queries from the app.
- **Auth is built in.** Email/password sign-up, sessions, token refresh, and keychain storage come from `supabase-swift`.
- **Security lives next to the data.** Row level security policies say exactly who can change which rows, so a modified client still can't edit someone else's review.
- **Real places without another API key.** Apple Maps (MapKit) is built into iOS, so nearby restaurants are real and free to search; only places with dishes are stored.
- **Relational data fits.** Restaurants → dishes → reviews is naturally relational; averages are a SQL `avg()` in a view instead of hand-maintained counters.
- **One server-side function where it's needed.** Deleting an auth user requires the service role key, so that one action runs in an Edge Function instead of the app.
- **Free tier** covers a class project, and it works the same from the simulator and a real phone.

Client: **SwiftUI** with `@Observable` state, `async/await` networking, `NavigationStack` on iPhone and `NavigationSplitView` on iPad, and CoreLocation for distance sorting.

## Out of scope

Sign in with Apple, a map view, dish photos, cuisine and price data (Apple Maps doesn't provide them), TestFlight, offline mode, moderation.
