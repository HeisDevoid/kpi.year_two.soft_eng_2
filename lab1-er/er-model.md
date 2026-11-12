# ER-модель DeskBook

```mermaid
erDiagram
    USER ||--o{ BOOKING : makes
    USER ||--o{ REVIEW : writes
    USER }o--o{ COWORKING : manages
    COWORKING ||--|{ WORKSPACE : contains
    WORKSPACE }o--o{ AMENITY : offers
    WORKSPACE ||--o{ BOOKING : "is reserved by"
    WORKSPACE ||--o{ REVIEW : "is reviewed in"
    BOOKING ||--o{ PAYMENT : "is paid by"

    USER {
        string fullName
        string email
        string phone
        string role "MEMBER | MANAGER"
    }
    COWORKING {
        string name
        string address
        time opensAt
        time closesAt
    }
    WORKSPACE {
        string label
        string kind "DESK | ROOM"
        int capacity
        decimal hourlyPrice
    }
    AMENITY {
        string name
    }
    BOOKING {
        datetime startAt
        datetime endAt
        string status "PENDING | CONFIRMED | CANCELLED | EXPIRED | COMPLETED"
        decimal totalPrice
        datetime holdExpiresAt
        string accessCode
    }
    PAYMENT {
        decimal amount
        string status "INITIATED | SUCCEEDED | DECLINED"
        datetime createdAt
    }
    REVIEW {
        int rating
        string comment
    }
```

## Зв'язки словами
- Користувач робить багато бронювань; бронювання належить одному користувачу.
- Коворкінг містить ≥1 місце; місце належить одному коворкінгу.
- Місце ↔ зручність (Wi-Fi, монітор, проєктор) — чисте «багато-до-багатьох», без сполучної таблиці й без атрибутів зв'язку.
- Менеджер ↔ коворкінг — «багато-до-багатьох» (менеджер може вести кілька коворкінгів, коворкінг — мати кількох менеджерів).
- Бронювання має 0..N спроб оплати (Payment): після відхилення можна повторити.
- Відгук пише користувач про конкретне місце.
