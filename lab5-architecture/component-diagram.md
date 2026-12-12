# Компонентна діаграма DeskBook

Побудовано за `spec.md`. Стиль архітектури — **шаровий моноліт (Layered Monolith)**: п'ять горизонтальних технічних шарів (UI, API, сервіси, доступ до даних, дані) без вертикального поділу на автономні доменні модулі.

Стрілка `A -->|I| B` означає: **A використовує** інтерфейс `I`, який **надає B**.

Зовнішній `PaymentGateway` взаємодіє з DeskBook лише через два порти на межі системи (білі вузли з товстою рамкою; Mermaid не ставить вузли на саму рамку, тому вони стоять біля її краю): вихідний `payment out` і вхідний `webhook in`. Інтерфейс підписано на відрізку, що перетинає межу; пунктир — асинхронний вебхук. Усередині межі всі залежності йдуть згори вниз і не утворюють циклів.

```mermaid
flowchart TB
    PG[[PaymentGateway]]

    subgraph DeskBook["Межа системи DeskBook · шаровий моноліт"]
        WI["webhook in"]:::port
        PO["payment out"]:::port
        subgraph L1["Шар 1 · UI"]
            WEB[WebApp]
        end
        subgraph L2["Шар 2 · API"]
            API[BackendAPI]
        end
        subgraph L3["Шар 3 · Сервіси"]
            HEW[HoldExpirationWorker]
            PS[PaymentService]
            BS[BookingService]
        end
        subgraph L4["Шар 4 · Доступ до даних"]
            REPO[BookingRepository]
        end
        subgraph L5["Шар 5 · Дані"]
            DB[(Database)]
        end
    end

    WEB -->|"IBookingApi<br/>IPaymentApi"| API
    PG -.->|"IWebhookReceiver"| WI
    WI --> API
    API -->|"IPaymentService"| PS
    API -->|"IBookingService"| BS
    PS -->|"IBookingService"| BS
    PS --> PO
    PO -->|"IPaymentGateway"| PG
    HEW -->|"IBookingService"| BS
    PS -->|"IRepository"| REPO
    BS -->|"IRepository"| REPO
    REPO -->|"IDbConnection"| DB

    classDef port fill:#ffffff,stroke:#333333,stroke-width:2px
```

## Інтерфейси
| Інтерфейс | Методи | Надає | Використовує |
|-----------|--------|-------|--------------|
| `IBookingApi` | `createBooking()`, `cancelBooking()` | BackendAPI | WebApp |
| `IPaymentApi` | `initPayment()`, `getPaymentStatus()` | BackendAPI | WebApp |
| `IWebhookReceiver` | `handleWebhook()` | BackendAPI | PaymentGateway |
| `IBookingService` | `createBooking()`, `confirmBooking()`, `expireBooking()`, `completeBooking()`, `cancelBooking()`, `findExpiredPending()`, `findFinished()` | BookingService | BackendAPI, PaymentService, HoldExpirationWorker |
| `IPaymentService` | `initPayment()`, `getPaymentStatus()`, `handleWebhook()` | PaymentService | BackendAPI |
| `IRepository` | `getWorkingHours()`, `checkOverlap()`, `getBooking()`, `insertBooking()`, `updateBooking()`, `insertPayment()`, `updatePayment()`, `getPaymentAndBooking()`, `findExpiredPending()`, `findFinished()` | BookingRepository | BookingService, PaymentService |
| `IPaymentGateway` | `createCheckout()` | PaymentGateway | PaymentService |
| `IDbConnection` | SQL-запити | Database | BookingRepository |

## Порти на межі системи
| Порт | Напрям | Інтерфейс | Усередині DeskBook | Зовні |
|------|--------|-----------|--------------------|-------|
| `payment out` | вихідний | `IPaymentGateway` (`createCheckout()`) | PaymentService | PaymentGateway |
| `webhook in` | вхідний, асинхронний вебхук | `IWebhookReceiver` (`handleWebhook()`) | BackendAPI | PaymentGateway |

## Трасування до попередніх лаб
| Компонент | Шар | Звідки |
|-----------|-----|--------|
| WebApp | UI | Лаб 3 (S1–S3, S5, S6) |
| BackendAPI | API | новий: єдина точка входу для WebApp і вебхуків |
| BookingService | сервіси | Лаб 3 (S1, S2, S4–S6), Лаб 4 (переходи станів) |
| PaymentService | сервіси | Лаб 3 (S1, S3, S6), Лаб 4 (повідомлення) |
| HoldExpirationWorker | сервіси | Лаб 3 (S4), Лаб 4 (`expireBooking()`, `completeBooking()`) |
| BookingRepository | доступ до даних | новий: ізолює сервіси від SQL; зберігає сутності Лаб 1 |
| Database | дані | Лаб 3, сутності Лаб 1 |
| PaymentGateway | зовнішній | Лаб 2 (актор), Лаб 3 і 4 (вебхук) |

### Поза обсягом діаграми
Діаграма покриває лише основний потік бронювання й оплати (див. «Поза обсягом» у `spec.md`): прецеденти Лаб 2 `UC2` з включеним `UC3` (Лаб 3, S1–S6) і `UC5` (Лаб 4, `cancelBooking()`), а також сутності Лаб 1 `Coworking`, `Workspace`, `Booking`, `Payment`. Саме їх означає «сутності Лаб 1» у таблиці вище. Свідомо не мають компонентів:

- Прецеденти Лаб 2: `UC1` «Переглянути коворкінги та вільні місця» / `UC4` «Фільтрувати місця за зручностями», `UC6` «Залишити відгук про коворкінг» / `UC8` «Переглянути відгуки», `UC7` «Керувати коворкінгами та місцями».
- Сутності Лаб 1: `User` (облік і авторизація користувачів поза обсягом, `Booking.user_id` лише зберігається), `Amenity` (зручності для фільтра `UC4`), `Review` (відгуки `UC6`/`UC8`).
