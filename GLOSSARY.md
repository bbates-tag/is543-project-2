# Dish Reviews

An iOS app where diners review specific dishes at nearby restaurants, so others know what to order.

## Language

**User**:
A signed-in person. Nothing in the app is visible without being a user.
_Avoid_: Account, member, guest

**Profile**:
The public face of a user: a unique display name shown beside their reviews and dishes.
_Avoid_: Account details, username

**Restaurant**:
A place found through Apple Maps that has at least one dish in the app. A place with no dishes is just a search result, not a restaurant record.
_Avoid_: Place, venue, location

**Rating**:
The whole-star value from 1 to 5 inside a review.
_Avoid_: Score, stars (as a noun for the entity)

**Dish**:
A menu item at one restaurant, shared by all users and owned by the user who created it.
_Avoid_: Item, menu item, food

**Dish photo**:
The single optional picture of a dish, owned by the user who uploaded it, who need not be the dish creator.
_Avoid_: Image, picture, gallery

**Review**:
One user's star rating of one dish. A user has at most one review per dish.
_Avoid_: Rating (that is the star value inside a review), comment

**Dish creator**:
The user who added a dish. Only the dish creator may edit it, and may delete it only while no other user has reviewed it.
_Avoid_: Owner, author
