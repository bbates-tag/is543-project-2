# Spec v0 (draft, pre-grilling): Dish-Level Restaurant Reviews

> Status: first draft written from the initial concept only. Open questions at the bottom are unresolved assumptions to be settled in the grilling session.

## Problem

Restaurant review apps rate the restaurant as a whole. A 4.5-star restaurant can still serve a bad dish, and a 3-star one can have one great plate. Diners deciding what to order have to dig through long free-text reviews to find mentions of specific dishes.

## Target users

- Diners who are at (or choosing between) nearby restaurants and want to know what to order.
- Diners who want to share which dishes were good or bad.

## Solution

An iOS app that shows restaurants near the user and, for each restaurant, a list of dishes with a star average. Users add dishes and review them.

## Entities

- **Restaurant**: a place found through Apple MapKit. We store only enough to link our data to the place.
- **Dish**: a menu item at one restaurant, created by a user.
- **Review**: one user's star rating and comment on one dish.
- **User**: an account (email + password) with a profile.

## CRUD flows

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| Restaurant | automatic (linked from MapKit) | yes | no | no |
| Dish | user | yes | user | user |
| Review | user | yes | user | user |
| User profile | at sign-up | yes | own | own |

## Rating

Each dish shows a star average. The average is computed server-side: the database keeps `rating_sum` and `rating_count` on the dish, maintained by a Postgres trigger on the reviews table.

## Hosting

- Supabase: Postgres database, Auth (email + password), auto-generated REST API.
- iOS client: Swift + SwiftUI, iOS 26, `supabase-swift` package.
- Restaurant search: Apple MapKit `MKLocalSearch`. No Google APIs.

## Stretch goals

- Sign in with Apple.

## Open questions (unresolved in v0)

1. Who may edit or delete a dish: only its creator, or anyone?
2. What happens to a dish's reviews when the dish is deleted?
3. Can a user review the same dish more than once?
4. How are duplicate dishes ("Pad Thai" vs "pad thai") prevented?
5. Is a comment required on a review, or stars only?
6. How is a MapKit place identified in our database?
7. When does a restaurant row get created in our database?
8. What does "nearby" mean (radius, sort order)?
9. Can a signed-out user browse?
10. What is in a user profile, and what does deleting it do to the user's dishes and reviews?
11. Do dishes have photos, prices, or categories?
