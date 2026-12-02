# Demo Script (3–5 minutes)

**Before you start**
- Phone charged, on Wi-Fi, screen mirroring ready (QuickTime → New Movie Recording → pick the iPhone).
- Sign out of the app. Have a fresh email ready, e.g. `brady+demo3@example.com` (Confirm email is off, so any address works).
- Optional: have the Supabase dashboard open on the **Table Editor → reviews** tab to show rows appearing.

---

### 1. Intro (20 s)
"What's Good? rates dishes, not restaurants. A restaurant can be great overall and still have a dish you should skip. Here every dish has its own star average."

### 2. Sign up (30 s)
1. Tap **Sign Up**. Enter a display name, the email, and a password. Tap **Create Account**.
2. Allow location when asked.
3. Say: "That's Supabase Auth. A database trigger just created my profile row. The session is saved in the keychain, so if I relaunch, I stay signed in."

### 3. Find a nearby restaurant (30 s)
1. On **Explore**, point out these are **real restaurants from Apple Maps**, **sorted by distance** from where I am.
2. Tap the **1 mi / 5 mi** filter to show it shrink, then back to **25 mi**.
3. Search "ramen": Apple Maps finds ramen places even if "ramen" isn't in the name. Clear it.
4. Tap a nearby restaurant.

### 4. Add a dish (30 s)
1. Tap **+** (Add Dish). Enter a name, short description, and price. Tap **Save**. Say: "This restaurant wasn't in my database until now. Adding its first dish saved it, keyed by its Apple Maps place ID."
2. It opens the new dish with "No reviews yet". Say: "Any signed-in user can add a dish. Only I can edit or delete it." Tap **⋯** to show Edit/Delete exist on my dish.

### 5. Review it (30 s)
1. Tap **Write a Review**. Pick **4 stars**, type a sentence, **Save**.
2. Point out the average now reads **4.0** with **1 review**. Say: "That number comes from a Postgres view, not from the phone."

### 6. Edit or delete the review → average updates (40 s)
1. Tap **Edit Your Review**, change to **5 stars**, **Save**. The average animates to **5.0**.
2. Go to the **My Reviews** tab: the review is listed. Swipe left → **Delete**.
3. Go back to the dish: average is back to "–" / 0 reviews.
4. (Optional) Open a dish another account added and show there's no ⋯ menu — I can't edit it, and row level security would reject it even if the app tried. (Prepare one beforehand with a second account.)

### 6b. Anti-troll safeguards (optional, 40 s)
- Point out the dish you added is **Unconfirmed** and shows **New** instead of a rank: one person can't make a dish look legit or put it on top.
- Try adding the same dish again with a slightly different name ("birria taco" vs "Birria Tacos") → **Did you mean…?**
- On someone else's dish, tap **⋯ → Report Dish**. Say: "Three reports hide it automatically; the rule lives in the database."
- Mention: you have to be within half a mile to add a dish, and accounts are capped at 10 dishes and 30 reviews a day by a database trigger.

### 7. Update or delete the account (40 s)
1. **Profile** tab → **Edit Display Name** → change it → **Save**. The new name shows at the top.
2. Tap **Delete Account** → confirm. You land on the sign-in screen.
3. Say: "Deleting an auth user needs the service role key, so the app calls an Edge Function. It checks my token and deletes only me. The key never ships in the app."
4. (Optional) Try signing in with the deleted account to show it's gone.

### 8. iPad (optional, 20 s)
Show the same app on the iPad simulator: three columns — restaurants, dishes, dish detail.

---

## Why SwiftUI and Supabase

- **SwiftUI fits a small team and two devices.** One codebase gives an iPhone tab layout and an iPad split view, and `@Observable` + `async/await` keep the state and networking code short and readable.
- **Supabase gave me a real backend without writing a server.** Hosted Postgres, Auth, and an auto-generated REST API meant I could spend my time on the app, and `supabase-swift` handles sessions and token refresh.
- **Security and correctness live in the database.** Row level security enforces "only edit your own", constraints enforce one review per dish, and the average rating is computed by SQL — so the rules hold even if the client is wrong.
