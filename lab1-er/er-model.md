# ER-модель DeskBook

Побудовано за `spec.md`.

```mermaid
erDiagram
    Coworking ||--o{ Workspace : has
    User ||--o{ Booking : creates
    Workspace ||--o{ Booking : receives
    Workspace }o--o{ Amenity : offers
    Booking ||--o{ Payment : "is paid by"
    User ||--o{ Review : writes
    Coworking ||--o{ Review : gets

    User {
        uuid id
        string email
        string full_name
        string phone
        string role "visitor / admin"
        datetime created_at
    }
    Coworking {
        uuid id
        string name
        string address
        string city
        time open_time
        time close_time
    }
    Workspace {
        uuid id
        uuid coworking_id
        string title
        string type "desk / meeting_room"
        decimal hourly_rate
        int capacity
        boolean is_active
    }
    Amenity {
        uuid id
        string name
        string icon_code
    }
    Booking {
        uuid id
        uuid user_id
        uuid workspace_id
        datetime start_time
        datetime end_time
        decimal total_price
        string status "pending / confirmed / cancelled / completed / expired"
        datetime hold_expires_at
        datetime created_at
    }
    Payment {
        uuid id
        uuid booking_id
        decimal amount
        string currency
        string status "pending / succeeded / failed"
        string provider_tx_id
        datetime paid_at
    }
    Review {
        uuid id
        uuid user_id
        uuid coworking_id
        int rating "1-5"
        string comment
        datetime created_at
    }
```
