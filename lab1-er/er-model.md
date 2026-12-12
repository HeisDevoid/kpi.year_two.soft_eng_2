# ER-модель DeskBook

Побудовано за `spec.md`. Концептуальна модель: сутності містять лише бізнес-атрибути, без сурогатних ключів (`id`) і зовнішніх ключів (`*_id`); звязки передаються кардинальностями.

```mermaid
erDiagram
    Coworking ||--o{ Workspace : has
    User ||--o{ Booking : creates
    Workspace ||--o{ Booking : receives
    Workspace }o--o{ Amenity : offers
    Booking ||--o{ Payment : "is paid by"
    Booking ||--o| Review : "is reviewed in"
    User ||--o{ Review : writes
    Coworking ||--o{ Review : gets

    User {
        string email
        string full_name
        string phone
        string role "visitor / admin"
        datetime created_at
    }
    Coworking {
        string name
        string address
        string city
        time open_time
        time close_time
    }
    Workspace {
        string title
        string type "desk / meeting_room"
        decimal hourly_rate
        int capacity
        boolean is_active
    }
    Amenity {
        string name
        string icon_code
    }
    Booking {
        datetime start_time
        datetime end_time
        decimal total_price
        string status "pending / confirmed / cancelled / completed / expired"
        datetime hold_expires_at
        string cancellation_reason "optional, set when status = cancelled"
        datetime created_at
    }
    Payment {
        decimal amount
        string currency
        string status "pending / succeeded / failed"
        string provider_tx_id "transaction id from payment provider, not FK"
        datetime paid_at
    }
    Review {
        int rating "1-5"
        string comment
        datetime created_at
    }
```
