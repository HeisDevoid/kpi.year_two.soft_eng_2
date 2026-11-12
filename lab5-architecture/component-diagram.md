# Компонентна діаграма DeskBook

Позначення: `((I...))` — інтерфейс (кружечок): стрілка від компонента до інтерфейсу з підписом `provides` — **provided**, пунктир до інтерфейсу — **required**.
Межа системи — блок `DeskBook`; усе поза ним — зовнішнє.

```mermaid
flowchart LR
    Member([Member / Manager])

    subgraph DeskBook["Межа системи: DeskBook"]
        UI[WebUI SPA]
        API[Backend API]

        subgraph Services["Сервіси"]
            BS[BookingService]
            AS[AvailabilityService]
            PS[PaymentService]
            NS[NotificationService]
            SCH[Scheduler]
        end

        DA[DataAccess: Repositories]
        DB[(Database)]

        IAPI((IBookingApi))
        IBOOK((IBooking))
        IAVAIL((IAvailability))
        IPAY((IPayment))
        IHOOK((IPaymentWebhook))
        INOTE((INotification))
        IREPO((IRepository))
    end

    PG[[PaymentGateway]]
    EMAIL[[EmailProvider]]

    Member --> UI
    UI -. requires .-> IAPI
    API -- provides --- IAPI

    API -. requires .-> IBOOK
    BS -- provides --- IBOOK

    BS -. requires .-> IAVAIL
    AS -- provides --- IAVAIL

    BS -. requires .-> IPAY
    PS -- provides --- IPAY

    BS -. requires .-> INOTE
    NS -- provides --- INOTE

    SCH -. requires .-> IBOOK

    PG --> IHOOK
    PS -- provides --- IHOOK
    IHOOK -.-> BS

    BS -. requires .-> IREPO
    AS -. requires .-> IREPO
    PS -. requires .-> IREPO
    DA -- provides --- IREPO
    DA --> DB

    PS -- "createCheckout (HTTPS)" --> PG
    NS -- "send email (SMTP/API)" --> EMAIL
```

## Модулі та трасування до попередніх моделей
| Компонент | Відповідає | Звідки |
|-----------|-----------|--------|
| WebUI | UI у S1–S5; актор Member/Manager | Лаб. 2, 3 |
| Backend API | вхід `createBooking`, webhook | Лаб. 3 (S1) |
| BookingService | Booking, стани PENDING→CONFIRMED/CANCELLED/EXPIRED | ER, Лаб. 4, FR-4…FR-9 |
| AvailabilityService | перевірка перетину, найближчі слоти (Workspace) | FR-1, FR-2, S2 |
| PaymentService | Payment, взаємодія з Gateway | ER, FR-5, FR-6, FR-8, S1/S3 |
| NotificationService | email з accessCode | FR-7, par/loop у S1 |
| Scheduler | `expireHolds` | FR-9, S4, Лаб. 4 timeout |
| DataAccess + Database | сутності ER | Лаб. 1 |
| PaymentGateway (зовн.) | актор Лаб. 2, повідомлення Лаб. 4 | Лаб. 2–4 |
| EmailProvider (зовн.) | реалізація NotificationService | FR-7 |

## Межа системи й зовнішні інтеграції
Зовні: PaymentGateway (платежі; вхідний webhook), EmailProvider (вихідний). Дані картки не заходять у систему (NFR-3).
Не включено (поза обсягом Лаб. 2): SMS, OAuth/Identity — автентифікацію припущено вбудованою в Backend API.
