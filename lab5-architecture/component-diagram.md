# Компонентна діаграма DeskBook

Побудовано за `spec.md`. Стиль архітектури — **шаровий моноліт (Layered Monolith)**: п'ять горизонтальних технічних шарів (UI, API, сервіси, доступ до даних, дані) без вертикального поділу на автономні доменні модулі.

Позначення:
- **Кружечок** — іменований інтерфейс. Їх лише чотири, усі на змінних або зовнішніх межах: UI ↔ API (`IBookingApi`, `IPaymentApi`) і платіжний шлюз (`IPaymentGateway`, `IWebhookReceiver`). Лінія без стрілки веде від кружечка до того, хто інтерфейс **надає** (lollipop), стрілка в кружечок — від того, хто його **використовує** (socket).
- **Проста стрілка** `A --> B` — внутрішня залежність шарового моноліту без окремого інтерфейсу: A викликає B. Методи наведено в таблиці «Внутрішні залежності».
- **Білі прямокутники з товстою рамкою** — порти на межі DeskBook: вихідний `payment out` і вхідний `webhook in`. Зовнішній `PaymentGateway` взаємодіє з системою лише через них. Mermaid не ставить вузли на саму рамку, тому порти стоять біля її краю. Пунктир — асинхронний вебхук.
- **Жирний підпис ліворуч у рамці** — назва шару. Він замінює заголовок підграфа, через який Mermaid проводив би стрілки.

Усередині межі всі залежності йдуть згори вниз і не утворюють циклів.

```mermaid
flowchart TB
    PG[[PaymentGateway]]
    IWR((IWebhookReceiver)):::iface
    IPG((IPaymentGateway)):::iface

    subgraph DeskBook["Межа системи DeskBook · шаровий моноліт"]
        WI["webhook in"]:::port
        PO["payment out"]:::port
        subgraph L1[" "]
            L1T["Шар 1 · UI"]:::layer
            WEB[WebApp]
        end
        subgraph L2[" "]
            L2T["Шар 2 · API"]:::layer
            IBA((IBookingApi)):::iface
            IPA((IPaymentApi)):::iface
            API[BackendAPI]
        end
        subgraph L3[" "]
            L3T["Шар 3 · Сервіси"]:::layer
            HEW[HoldExpirationWorker]
            PS[PaymentService]
            BS[BookingService]
        end
        subgraph L4[" "]
            L4T["Шар 4 · Доступ до даних"]:::layer
            REPO[BookingRepository]
        end
        subgraph L5[" "]
            L5T["Шар 5 · Дані"]:::layer
            DB[(Database)]
        end
    end

    PG -.-> IWR
    IWR --- WI
    WI --> API
    PS --> PO
    PO --> IPG
    IPG --- PG
    WEB --> IBA
    WEB --> IPA
    IBA --- API
    IPA --- API
    API --> PS
    API --> BS
    PS --> BS
    HEW --> BS
    PS --> REPO
    BS --> REPO
    REPO --> DB

    classDef port fill:#ffffff,stroke:#333333,stroke-width:2px
    classDef iface fill:#ffffff,stroke:#333333,font-size:12px
    classDef layer fill:none,stroke:none,font-weight:bold
```

## Інтерфейси
| Інтерфейс | Методи | Надає | Використовує |
|-----------|--------|-------|--------------|
| `IBookingApi` | `createBooking()`, `cancelBooking(reason)` | BackendAPI | WebApp |
| `IPaymentApi` | `initPayment()`, `getPaymentStatus()` | BackendAPI | WebApp |
| `IWebhookReceiver` | `handleWebhook()` | BackendAPI (через порт `webhook in`) | PaymentGateway |
| `IPaymentGateway` | `createCheckout()` | PaymentGateway | PaymentService (через порт `payment out`) |

## Внутрішні залежності
Звичайні залежності всередині моноліту, без окремих інтерфейсів. Методи збережено для трасування до Лаб 3–4.

| Залежність | Методи | Звідки |
|------------|--------|--------|
| BackendAPI → BookingService | `createBooking()`, `cancelBooking(reason)` | Лаб 3 (S1, S2, S5–S7), Лаб 4 (`→ cancelled`) |
| BackendAPI → PaymentService | `initPayment()`, `getPaymentStatus()`, `handleWebhook()` | Лаб 3 (S1–S3, S5, S6, S8), Лаб 4 (`handleWebhook()`) |
| PaymentService → BookingService | `confirmBooking()` | Лаб 3 (S1), Лаб 4 (`pending → confirmed` після `handleWebhook(succeeded)`) |
| HoldExpirationWorker → BookingService | `findExpiredPending()`, `expireBooking()`, `findFinished()`, `completeBooking()` | Лаб 3 (S4), Лаб 4 (`→ expired`, `→ completed`); `findFinished()` новий |
| BookingService → BookingRepository | `getWorkspace()`, `getWorkingHours()`, `checkOverlap()`, `insertBooking()`, `getBooking()`, `updateBooking()`, `findExpiredPending()`, `findFinished()` | Лаб 3 (S1, S2, S4–S7), Лаб 4 |
| PaymentService → BookingRepository | `insertPayment()`, `updatePayment()`, `getPaymentAndBooking()` | Лаб 3 (S1–S3, S5, S6, S8) |
| BookingRepository → Database | SQL-запити до `Coworking`, `Workspace`, `Booking`, `Payment` | Лаб 1 (сутності), Лаб 3 |

## Порти на межі системи
| Порт | Напрям | Інтерфейс | Усередині DeskBook | Зовні |
|------|--------|-----------|--------------------|-------|
| `payment out` | вихідний | `IPaymentGateway` (`createCheckout()`) | PaymentService | PaymentGateway |
| `webhook in` | вхідний, асинхронний вебхук | `IWebhookReceiver` (`handleWebhook()`) | BackendAPI | PaymentGateway |

## Трасування до попередніх лаб
| Компонент | Шар | Звідки |
|-----------|-----|--------|
| WebApp | UI | Лаб 3 (S1–S3, S5–S7) |
| BackendAPI | API | новий: єдина точка входу для WebApp і вебхуків |
| BookingService | сервіси | Лаб 3 (S1, S2, S4–S7), Лаб 4 (переходи станів) |
| PaymentService | сервіси | Лаб 3 (S1–S3, S5, S6, S8), Лаб 4 (повідомлення) |
| HoldExpirationWorker | сервіси | Лаб 3 (S4), Лаб 4 (`expireBooking()`, `completeBooking()`) |
| BookingRepository | доступ до даних | новий: ізолює сервіси від SQL; зберігає сутності Лаб 1 |
| Database | дані | Лаб 3, сутності Лаб 1 |
| PaymentGateway | зовнішній | Лаб 2 (актор), Лаб 3 і 4 (вебхук) |

### Поза обсягом діаграми
Діаграма покриває лише основний потік бронювання й оплати (див. «Поза обсягом» у `spec.md`): прецеденти Лаб 2 `UC2` з включеним `UC3` (Лаб 3, S1–S8) і `UC5` (Лаб 4, `cancelBooking(reason)`), а також сутності Лаб 1 `Coworking`, `Workspace`, `Booking`, `Payment`. Саме їх означає «сутності Лаб 1» у таблиці вище. Свідомо не мають компонентів:

- Прецеденти Лаб 2: `UC1` «Переглянути коворкінги та вільні місця» / `UC4` «Фільтрувати місця за зручностями», `UC6` «Залишити відгук про коворкінг» / `UC8` «Переглянути відгуки», `UC7` «Керувати коворкінгами та місцями».
- Сутності Лаб 1: `User` (облік і авторизація користувачів поза обсягом, `Booking.user_id` лише зберігається), `Amenity` (зручності для фільтра `UC4`), `Review` (відгуки `UC6`/`UC8`).
