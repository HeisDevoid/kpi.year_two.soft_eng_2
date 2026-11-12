# Sequence-діаграми UC2 «Забронювати місце»

Учасники (узгоджені з ER і майбутніми компонентами Лаб. 5):
Member (актор), WebUI, BookingService (працює з Booking), AvailabilityService (працює з Workspace/Booking),
PaymentService (працює з Payment), PaymentGateway (зовнішня система), NotificationService, Database, Scheduler.
Кожна діаграма відповідає сценарію з `lab2-requirements/booking.feature`.

## S1. Успішне бронювання з оплатою (FR-1, FR-4, FR-5, FR-6, FR-7)

```mermaid
sequenceDiagram
    actor M as Member
    participant UI as WebUI
    participant BS as BookingService
    participant AS as AvailabilityService
    participant PS as PaymentService
    participant PG as PaymentGateway
    participant NS as NotificationService
    participant DB as Database

    M->>UI: selectSlot(workspaceId, startAt, endAt)
    activate UI
    UI->>BS: createBooking(memberId, workspaceId, startAt, endAt)
    activate BS
    BS->>AS: checkAvailability(workspaceId, startAt, endAt)
    activate AS
    AS->>DB: findOverlapping(workspaceId, startAt, endAt)
    DB-->>AS: []
    AS-->>BS: available
    deactivate AS
    BS->>DB: insertBooking(status=PENDING, totalPrice, holdExpiresAt=now+10m)
    DB-->>BS: bookingId
    BS->>PS: initiatePayment(bookingId, totalPrice)
    activate PS
    PS->>DB: insertPayment(status=INITIATED)
    PS->>PG: createCheckout(paymentId, amount)
    PG-->>PS: paymentUrl
    PS-->>BS: paymentUrl
    deactivate PS
    BS-->>UI: bookingId, paymentUrl
    deactivate BS
    UI-->>M: redirect to paymentUrl
    deactivate UI

    Note over M,PG: Member оплачує на стороні PaymentGateway (дані картки не потрапляють у DeskBook)

    PG->>PS: paymentResult(paymentId, SUCCEEDED)
    activate PS
    PS->>DB: updatePayment(status=SUCCEEDED)
    PS->>BS: onPaymentResult(bookingId, SUCCEEDED)
    activate BS
    BS->>DB: updateBooking(status=CONFIRMED, accessCode)
    par Сповіщення Member
        BS->>NS: sendConfirmation(bookingId, accessCode)
        activate NS
        loop до 3 спроб, поки email не доставлено
            NS->>M: email(bookingDetails, accessCode)
        end
        deactivate NS
    and Оновлення UI
        BS->>UI: bookingConfirmed(bookingId)
    end
    deactivate BS
    deactivate PS
```

## S2. Конфлікт слота (FR-1, FR-2)

```mermaid
sequenceDiagram
    actor M as Member
    participant UI as WebUI
    participant BS as BookingService
    participant AS as AvailabilityService
    participant DB as Database

    M->>UI: selectSlot(workspaceId, startAt, endAt)
    activate UI
    UI->>BS: createBooking(memberId, workspaceId, startAt, endAt)
    activate BS
    BS->>AS: checkAvailability(workspaceId, startAt, endAt)
    activate AS
    AS->>DB: findOverlapping(workspaceId, startAt, endAt)
    DB-->>AS: [booking CONFIRMED 11:00-12:00]
    alt є перетин із PENDING/CONFIRMED
        AS->>DB: findNearestFreeIntervals(workspaceId, duration, limit=3)
        DB-->>AS: intervals[0..3]
        AS-->>BS: conflict(intervals)
    else перетину немає
        AS-->>BS: available
    end
    deactivate AS
    BS-->>UI: error SLOT_TAKEN, suggestions
    deactivate BS
    UI-->>M: показати до 3 альтернативних інтервалів
    deactivate UI
```

## S3. Оплату відхилено (FR-8)

```mermaid
sequenceDiagram
    actor M as Member
    participant UI as WebUI
    participant BS as BookingService
    participant PS as PaymentService
    participant PG as PaymentGateway
    participant DB as Database

    PG->>PS: paymentResult(paymentId, DECLINED, reason)
    activate PS
    PS->>DB: updatePayment(status=DECLINED)
    PS->>BS: onPaymentResult(bookingId, DECLINED, reason)
    activate BS
    alt Booking ще PENDING
        BS->>DB: updateBooking(status=CANCELLED)
        BS->>UI: paymentDeclined(bookingId, reason)
        activate UI
        UI-->>M: показати причину відхилення
        deactivate UI
    else Booking уже EXPIRED
        Note right of BS: результат ігнорується, слот уже звільнено
    end
    deactivate BS
    deactivate PS
```

## S4. Час утримання вичерпано (FR-9)

```mermaid
sequenceDiagram
    participant SCH as Scheduler
    participant BS as BookingService
    participant DB as Database

    loop щохвилини
        SCH->>BS: expireHolds(now)
        activate BS
        BS->>DB: findPendingWithHoldExpiredBefore(now)
        DB-->>BS: bookings[]
        opt список не порожній
            BS->>DB: updateBookings(status=EXPIRED)
        end
        deactivate BS
    end
```

## S5. Інтервал поза робочими годинами (FR-3)

```mermaid
sequenceDiagram
    actor M as Member
    participant UI as WebUI
    participant BS as BookingService
    participant DB as Database

    M->>UI: selectSlot(workspaceId, 21:00, 23:00)
    activate UI
    UI->>BS: createBooking(memberId, workspaceId, startAt, endAt)
    activate BS
    BS->>DB: getWorkingHours(workspaceId)
    DB-->>BS: opensAt=08:00, closesAt=22:00
    alt інтервал у межах робочих годин
        BS-->>UI: continue (див. S1)
    else інтервал виходить за межі
        BS-->>UI: error OUT_OF_HOURS
    end
    deactivate BS
    UI-->>M: показати повідомлення про робочі години
    deactivate UI
```
