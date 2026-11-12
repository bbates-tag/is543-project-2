# Storyboard

Low-fidelity wireframes of every screen, with arrows for the navigation between them. Each arrow is labelled with the action that triggers it. Solid arrows push a screen, dashed arrows open a sheet, and the double-headed arrow is the tab bar.

![Storyboard: wireframes of the ten screens connected by navigation arrows](storyboard.png)

## Screens

1. **Sign In** shows email and password fields, a Sign In button, and a Create account link. **Read** User (authenticate).
2. **Sign Up** shows display name, email, and password fields and a Sign Up button. **Create** User and Profile.
3. **Nearby** shows a search field, a map with pins, and a closest-first list of restaurants with each one's dish count. **Read** Restaurants.
4. **Restaurant Detail** shows the restaurant's name and address, its dishes sorted best average first, and a + button. **Read** Restaurant and Dishes.
5. **Dish Detail** shows the dish photo, star average, price, description, and every review, with links to add a photo or a review and an Edit button for the creator. **Read** Dish, Reviews, and Dish photo.
6. **Add / Edit Dish** (sheet) shows name, description, and price fields, plus Delete Dish when editing. **Create, Update, Delete** Dish (the first dish also **creates** the Restaurant).
7. **Add / Edit Review** (sheet) shows a 1–5 star picker and a comment field, plus Delete Review when editing. **Create, Update, Delete** Review.
8. **Photo Picker** (sheet) shows the photo library, plus Remove Photo when the current photo is mine. **Create, Update, Delete** Dish photo.
9. **Profile** shows my display name, an Edit Profile link, my reviews, and Sign Out and Delete Account buttons. **Read** Profile and my Reviews; **Delete** User.
10. **Edit Profile** (sheet) shows a display name field. **Update** Profile.

The wireframes use the same screens, labels, and sample data as the SwiftUI shell in the Xcode project. A vector copy of the image is in [storyboard.svg](storyboard.svg).

## Appendix: Navigation flow

The same navigation as a flowchart, without the screen contents.

```mermaid
flowchart TD
    Launch([App launch]) --> Check{Signed in?}
    Check -- no --> SignIn[Sign In]
    Check -- yes --> Tabs

    SignIn -- "Create account" --> SignUp[Sign Up]
    SignUp -- "Back" --> SignIn
    SignIn -- "success" --> Tabs
    SignUp -- "success" --> Tabs

    subgraph Tabs [Tab bar]
        Nearby[Nearby<br/>map + list + search]
        Profile[Profile]
    end

    Nearby -- "tap restaurant" --> Restaurant[Restaurant Detail<br/>dishes, best first]
    Restaurant -- "tap dish" --> Dish[Dish Detail<br/>photo, average, reviews]
    Restaurant -. "Add dish" .-> DishForm[[Add / Edit Dish]]
    Dish -. "Edit dish (creator)" .-> DishForm
    Dish -. "Add or edit my review" .-> ReviewForm[[Add / Edit Review]]
    Dish -. "Add or replace photo" .-> PhotoPicker[[Photo Picker]]

    Profile -- "tap one of my reviews" --> Dish
    Profile -. "Edit profile" .-> ProfileForm[[Edit Profile]]
    Profile -- "Sign out / Delete account" --> SignIn
```
