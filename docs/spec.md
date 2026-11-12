# Spec: Dish-Level Restaurant Reviews

> Final spec, produced with the `to-spec` skill from the v0 draft ([spec-v0.md](spec-v0.md)) and the grilling session ([grill-notes.md](grill-notes.md)). Vocabulary follows [GLOSSARY.md](../GLOSSARY.md).

## Problem Statement

Restaurant review apps rate the restaurant as a whole. A 4.5-star restaurant can still serve a bad dish, and a 3-star one can have one great plate. A diner deciding what to order has to dig through long free-text reviews hoping someone mentioned a specific dish.

## Target Users

- **The diner at the table**: is at a restaurant now (or choosing between nearby ones) and wants to know which dishes are good before ordering.
- **The contributor**: has just eaten and wants to record, in a few seconds, whether a dish was good.

Both are the same kind of account; there are no admin or restaurant-owner roles.

## Solution

An iOS app that shows restaurants near the user, or lets them search for the one they are at. Each restaurant shows its dishes, best-rated first. Each dish shows its star average, an optional photo, and individual reviews. Users add dishes, add a dish photo, and leave one star review per dish.

## Entities

| Entity | What it is | Key fields |
|---|---|---|
| **Restaurant** | A place from Apple Maps that has at least one dish. Saved the first time a dish is added to it. | Apple place identifier (unique), name, address, latitude, longitude |
| **Dish** | A menu item at one restaurant, owned by its creator. | name (required, max 80, unique per restaurant ignoring case), description (optional), price (optional), rating sum, rating count, average |
| **Dish photo** | The single optional picture of a dish, owned by whoever uploaded it. | dish (one photo per dish), uploader, file location in storage |
| **Review** | One user's rating of one dish. At most one per user per dish. | rating (whole stars 1–5, required), comment (optional, max 500) |
| **User / Profile** | A signed-in person and their public display name. | display name (unique) |

Relationships: a restaurant has many dishes; a dish has many reviews and zero or one photo; a user creates many dishes, writes many reviews, and uploads many photos.

## CRUD Flows

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| Restaurant | Automatic, when the first dish is added to a MapKit place | All users | Never | Never |
| Dish | Any user, from a restaurant screen | All users | Dish creator only | Dish creator only, and only while no other user has reviewed it |
| Dish photo | Any user, while the dish has no photo | All users | Uploader only (replace) | Uploader only |
| Review | Any user, once per dish | All users | Own review only | Own review only |
| Profile | Automatic at sign-up | All users (display name) | Own only | Own only (delete account) |

**Delete account** removes the user's profile, reviews, and photos, and deletes their dishes that nobody else has reviewed. Dishes that other users have reviewed stay and show the creator as "deleted user".

## Hosting Choice

- **Backend: Supabase.** Postgres database, Supabase Auth (email + password), the auto-generated REST API, and Supabase Storage for dish photos. Chosen because it gives a hosted relational database, auth, and an API without writing or deploying a server, and because access rules live in the database as row-level security.
- **Client:** Swift + SwiftUI, iOS 26, using the `supabase-swift` package.
- **Restaurant data:** Apple MapKit `MKLocalSearch`. No Google APIs.

## User Stories

1. As a new user, I want to sign up with email, password, and a display name, so that my reviews are attributed to me without showing my email.
2. As a returning user, I want to sign in with email and password, so that I can get back to my reviews.
3. As a user, I want to stay signed in between launches, so that I don't retype my password every time.
4. As a user, I want to sign out, so that someone else using my phone can't post as me.
5. As a diner, I want to see restaurants within about 2 km of me on a map and in a list, closest first, so that I can pick where to eat.
6. As a diner, I want to search for a restaurant by name, so that I can quickly find the one I'm sitting in.
7. As a diner, I want to pan the map and search that area, so that I can look at restaurants somewhere I'm going later.
8. As a diner who denied location access, I want the map to still work from a default area, so that the app isn't useless.
9. As a diner, I want to see which nearby restaurants already have dishes and how many, so that I know where there is something to read.
10. As a diner, I want to open a restaurant and see its dishes sorted by star average, so that the best dishes are at the top.
11. As a diner, I want dishes with no reviews listed last, so that unrated dishes don't push rated ones down.
12. As a diner, I want to open a dish and see its average, review count, photo, description, and price, so that I can decide whether to order it.
13. As a diner, I want to read individual reviews with the reviewer's display name and date, so that I can judge the average.
14. As a contributor, I want to add a dish with a name and optional description and price, so that a dish missing from the list can be reviewed.
15. As a contributor, I want to be told when a dish with the same name already exists at that restaurant, so that I review the existing one instead of creating a duplicate.
16. As a dish creator, I want to edit my dish's name, description, and price, so that I can fix a typo.
17. As a dish creator, I want to delete my dish while nobody else has reviewed it, so that I can remove a mistake.
18. As a reviewer, I want my review to survive even if the dish creator wants the dish gone, so that my contribution isn't erased by someone else.
19. As a contributor, I want to add a photo to a dish that has none, even if I didn't create the dish, so that dishes get photos even when the creator forgot to take one.
20. As a photo uploader, I want to replace or remove my photo, so that I can fix a bad picture.
21. As a contributor, I want to rate a dish 1–5 stars with an optional comment, so that reviewing takes a few seconds.
22. As a reviewer, I want "Add review" to become "Edit your review" once I've reviewed a dish, so that a second visit updates my opinion rather than counting twice.
23. As a reviewer, I want to delete my review, so that I can withdraw it.
24. As a diner, I want the dish average to update immediately after any review is added, changed, or deleted, so that the number I see is correct.
25. As a user, I want a profile screen with my display name and a list of my reviews, so that I can find and edit what I've written.
26. As a user, I want to change my display name, so that I can fix or update it.
27. As a user, I want to delete my account and my reviews, so that I can leave the app completely.
28. As a user, I want nobody else to be able to change my reviews, dishes, photo, or profile, so that my content is really mine.

## Implementation Decisions

- **Sign-in is required.** Nothing is shown to signed-out users, so every screen can assume a current user and every read policy is "signed-in users".
- **Restaurants are created lazily.** The nearby screen shows live MapKit results. A restaurant row is inserted only when the first dish is added, keyed by the MapKit place identifier. Name, address, and coordinates are cached on the row so a dish can show where it is without calling MapKit again. Users can insert restaurants but never update or delete them.
- **Nearby:** a MapKit points-of-interest search limited to restaurants, about 2 km around the user, sorted by distance. A "search this area" action re-runs it for the visible map region. Without location permission the map starts on a default region.
- **Search:** a text field on the nearby screen that runs a MapKit name search limited to restaurants and biased to the visible region. Results replace the nearby list until the field is cleared.
- **Dish counts on the nearby list** come from one query to our database for the place identifiers MapKit returned.
- **Ratings are computed server-side.** Each dish stores `rating_sum` and `rating_count`, maintained by a Postgres trigger on reviews (insert, update, delete). The average is a generated column. The app never writes these columns; column-level privileges prevent it.
- **One review per user per dish** is a unique constraint on (dish, user).
- **Duplicate dishes** are blocked by a unique index on (restaurant, lower-cased name). The app turns that error into a message pointing at the existing dish.
- **Dish photos are their own table**, one row per dish, because the uploader may not be the dish creator and has separate ownership. Image files live in a Supabase Storage bucket; the table stores the path.
- **Ownership is enforced by row-level security**, not by the app: update/delete policies compare the row's owner to the signed-in user. The "can't delete a dish others have reviewed" rule is part of the dish delete policy.
- **Profiles** are created by a database trigger when an auth user is created, using the display name sent at sign-up. Display names are unique ignoring case.
- **Account deletion** is one database function called by the app, so the multi-step rule (delete unreviewed dishes, keep reviewed ones, remove the user) runs atomically on the server.
- **App structure:** a root view switches between the auth screens and a two-tab interface (Nearby, Profile). Each tab has its own navigation stack. Add/edit forms are presented as sheets. One form view serves both add and edit for dishes, and likewise for reviews.
- **Client models** are Codable structs mirroring the tables, with snake_case column names mapped to camelCase properties.

## Testing Decisions

- A good test checks behaviour visible from outside: given these rows and this signed-in user, this operation succeeds or fails and the dish average is this. It does not check how the trigger is written.
- **Tested module: the database rules**, as SQL tests run against a local database: the rating trigger (insert, update, delete, and account deletion), one review per user per dish, duplicate dish names, the dish delete rule, the one-photo rule, and every "own rows only" policy.
- **Not automated: the SwiftUI screens.** They are checked by hand in the simulator for this class.
- There is no prior art in the codebase; the project is a new Xcode template.

## Out of Scope

- Editing or deleting restaurants; restaurant owner accounts; admin or moderation tools.
- Reporting or flagging reviews and photos.
- Multiple reviews per user per dish, half stars, review photos.
- Offline use.
- iPad-specific layouts.

## Stretch Goals

1. Sign in with Apple.
2. Guest browsing (read without an account).
3. Search by dish name across nearby restaurants ("who has good ramen near me").
4. A photo gallery per dish instead of a single photo.
5. Dish categories (starter, main, dessert) and fuzzy duplicate detection.

## Further Notes

- `to-spec` normally publishes the spec to an issue tracker. This project has none, so the spec is saved as this file, with the Target Users, Entities, CRUD Flows, Hosting Choice, and Stretch Goals sections added because the assignment requires them.
- The data design is in [erd.md](erd.md) and [../supabase/schema.sql](../supabase/schema.sql); the screens are in [storyboard.md](storyboard.md).
