# Grill Notes: what changed from spec v0 to the final spec

**Process.** Claude Code drafted [spec-v0.md](spec-v0.md) from my one-paragraph concept and the decisions I had already made, then ran the `grill-with-docs` skill from [mattpocock/skills](https://github.com/mattpocock/skills) (the repo has no skill named `grill-me-docs`; `grill-with-docs` is the one that grills and writes docs). The AI asked 11 questions over 6 rounds, one or two at a time, each with a recommended answer. I answered every question myself. The `to-spec` skill then turned the conversation into [spec.md](spec.md), and the `domain-modeling` part of the skill produced [GLOSSARY.md](../GLOSSARY.md) as terms were settled.

## Questions and decisions

| # | Question | My answer | Effect on the spec |
|---|---|---|---|
| 1 | Who can edit or delete a dish? | Creator only; delete is blocked once another user has reviewed it. | New rule in CRUD flows and in the dish delete security policy. |
| 2 | Can a user review a dish more than once? | No, one review per user per dish. | Unique constraint; "Add review" becomes "Edit your review". |
| 3 | When is a restaurant saved to our database? | Only when its first dish is added, keyed by Apple's place identifier. | Restaurants are created lazily; the nearby list is live MapKit data. |
| 4 | What is in a review? | Required 1–5 whole stars, optional comment up to 500 characters. | Review fields fixed; half stars and review photos ruled out. |
| 5 | Can signed-out users browse? | No, sign-in is required. | One navigation path; guest browsing moved to stretch goals. |
| 6 | What is in a profile, and what does deleting an account do? | Unique display name. Deleting removes my reviews and my unreviewed dishes; dishes others reviewed stay as "deleted user". | Profile entity defined; account deletion became a server-side function. |
| 7 | What does "nearby" mean? | About 2 km, closest first, map plus list, "search this area", default region if location is denied. **I added: there must be a search feature to find the restaurant I'm at.** | Nearby defined; search added to core scope. |
| 8 | What fields does a dish have, and how are duplicates stopped? | Name, optional description, optional price; no two dishes with the same name (ignoring case) at one restaurant. **I added: an optional photo, and if a dish has none, other users can upload one.** | Dish fields fixed; duplicate rule added; photos moved from "not mentioned" into core scope. |
| 9 | What are the photo rules? | One photo per dish; anyone can add it when missing; only the uploader can replace or remove it. | New Dish photo entity with its own owner, separate from the dish. |
| 10 | What does search cover? | Restaurant name via MapKit, on the nearby screen. | Dish-name search moved to stretch goals. |
| 11 | Remaining defaults and testing? | Dishes sorted best first with unrated last; profile lists my reviews; nearby list shows dish counts; automated tests cover the database rules only. | Sort order, profile contents, and testing section added. |

## Summary of changes from v0

**Added**
- A fifth entity, **Dish photo**, with different ownership from the dish (my idea in Q8, shaped in Q9).
- **Restaurant search by name** as a core feature (my addition in Q7).
- Dish fields: description and price. Review fields: rating range and comment limit.
- Rules v0 had no answer for: one review per user per dish, no duplicate dish names, creator-only dish edits, no deleting a dish others have reviewed.
- A definition of "nearby" (about 2 km, closest first) and what happens without location permission.
- Account deletion behaviour, and that it runs on the server.
- A testing section and an out-of-scope section.
- Four more stretch goals (guest browsing, dish-name search, photo gallery, categories and fuzzy duplicates). v0 had only Sign in with Apple.

**Changed**
- Restaurant "Create" went from "automatic (linked from MapKit)" to a precise rule: saved when the first dish is added.
- Dish "Delete" went from "user" to "creator, and only while nobody else has reviewed it".
- "User" was split into User (the signed-in person) and Profile (the public display name).

**Unchanged**
- The problem, Supabase as host, MapKit for restaurant data, email + password auth, and the server-side rating trigger.

**Resolved**
- All 11 open questions listed at the bottom of v0 now have an answer in the final spec.
