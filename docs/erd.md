# Entity Relationship Diagram

The SQL that implements this diagram is in [../supabase/schema.sql](../supabase/schema.sql).

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "has"
    PROFILES ||--o{ DISHES : "creates"
    PROFILES ||--o{ REVIEWS : "writes"
    PROFILES ||--o{ DISH_PHOTOS : "uploads"
    RESTAURANTS ||--|{ DISHES : "serves"
    DISHES ||--o{ REVIEWS : "receives"
    DISHES ||--o| DISH_PHOTOS : "shows"

    AUTH_USERS {
        uuid id PK
        text email
        text encrypted_password
    }
    PROFILES {
        uuid id PK,FK "auth.users.id"
        text display_name UK "2-30 chars, unique ignoring case"
        timestamptz created_at
    }
    RESTAURANTS {
        uuid id PK
        text apple_place_id UK "MapKit place identifier"
        text name
        text address "nullable"
        float8 latitude
        float8 longitude
        timestamptz created_at
    }
    DISHES {
        uuid id PK
        uuid restaurant_id FK
        uuid created_by FK "profiles.id, null = deleted user"
        text name "1-80 chars, unique per restaurant"
        text description "nullable"
        numeric price "nullable"
        int rating_sum "set by trigger"
        int rating_count "set by trigger"
        numeric rating_avg "generated: sum / count"
        timestamptz created_at
        timestamptz updated_at
    }
    REVIEWS {
        uuid id PK
        uuid dish_id FK
        uuid user_id FK "profiles.id"
        smallint rating "1-5"
        text comment "nullable, max 500"
        timestamptz created_at
        timestamptz updated_at
    }
    DISH_PHOTOS {
        uuid dish_id PK,FK "one photo per dish"
        uuid uploaded_by FK "profiles.id"
        text storage_path "file in Supabase Storage"
        timestamptz created_at
    }
```

## Relationships

| Relationship | Cardinality | When the parent is deleted |
|---|---|---|
| auth.users → profiles | one to one | profile is deleted |
| profiles → dishes | one to many | dish stays, `created_by` becomes null ("deleted user") |
| profiles → reviews | one to many | reviews are deleted |
| profiles → dish_photos | one to many | photos are deleted |
| restaurants → dishes | one to many (at least one) | not allowed; restaurants are never deleted |
| dishes → reviews | one to many | reviews are deleted |
| dishes → dish_photos | one to zero-or-one | photo is deleted |

## Rules the database enforces

- **Server-side rating:** a trigger on `reviews` adds to or subtracts from `dishes.rating_sum` and `rating_count` on every insert, update, and delete. `rating_avg` is a generated column. The app has no permission to write any of the three.
- **One review per user per dish:** unique on `(dish_id, user_id)`.
- **No duplicate dishes:** unique on `(restaurant_id, lower(name))`.
- **One photo per dish:** `dish_id` is the primary key of `dish_photos`.
- **Row-level security:** signed-in users read everything; a user can update or delete only rows they own (`created_by`, `user_id`, `uploaded_by`, or their own profile `id`). A dish creator cannot delete a dish that another user has reviewed. Restaurants can be inserted but never updated or deleted.

`auth.users` is Supabase's built-in table; the app only defines the other five.
