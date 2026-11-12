# Компонентна діаграма DeskBook

Mermaid не має нативних component-діаграм, тому інтерфейси подано підписами на ребрах (ball-and-socket), а provided/required — таблицею.
Межа системи — блок `DeskBook`; усе поза ним — зовнішнє.

```mermaid
flowchart TB
    Member([Member / Manager])

    subgraph DeskBook["Межа системи: DeskBook"]
        direction TB
        UI[WebUI SPA]
        API[Backend API]
        BS[BookingService]
        AS[AvailabilityService]
        PS[PaymentService]
        NS[NotificationService]
        SCH[Scheduler]
        DA[DataAccess]
        DB[(Database)]
    end

    PG[[PaymentGateway]]
    EMAIL[[EmailProvider]]

    Member --> UI
    UI -->|"IBookingApi"| API
    API -->|"IBooking"| BS
    SCH -->|"IBooking"| BS
    BS -->|"IAvailability"| AS
    BS -->|"IPayment"| PS
    BS -->|"INotification"| NS
    BS -->|"IRepository"| DA
    AS -->|"IRepository"| DA
    PS -->|"IRepository"| DA
    DA --> DB
    PS -->|"createCheckout (HTTPS)"| PG
    PG -->|"IPaymentWebhook"| API
    API -->|"IPayment (webhook)"| PS
    PS -->|"IBooking (onPaymentResult)"| BS
    NS -->|"send (SMTP/API)"| EMAIL
```

Читання: стрілка `A -->|I| B` означає, що **A вимагає (required)** інтерфейс I, який **B надає (provided)**.

| Інтерфейс | Provided | Required |
|-----------|----------|----------|
| IBookingApi | Backend API | WebUI |
| IBooking | BookingService | Backend API, Scheduler, PaymentService |
| IAvailability | AvailabilityService | BookingService |
| IPayment | PaymentService | BookingService |
| INotification | NotificationService | BookingService |
| IRepository | DataAccess | BookingService, AvailabilityService, PaymentService |
| IPaymentWebhook | Backend API (приймає від Gateway, передає в PaymentService) | PaymentGateway (зовнішній) |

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
