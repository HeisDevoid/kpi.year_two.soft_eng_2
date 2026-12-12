# Sequence-діаграми «Забронювати місце»

Побудовано за `spec.md`. Сценарії S1–S8 відповідають `lab2-requirements/booking.feature`.

## S1. Успішне бронювання

```mermaid
sequenceDiagram
    actor V as Visitor
    participant W as WebApp
    participant B as BookingService
    participant P as PaymentService
    participant D as Database
    participant G as PaymentGateway

    V->>W: bookWorkspace(workspace_id, start_time, end_time)
    activate W
    W->>B: createBooking(workspace_id, start_time, end_time)
    activate B
    B->>D: getWorkspace(workspace_id)
    D-->>B: is_active = true
    B->>D: getWorkingHours(workspace_id)
    D-->>B: open_time, close_time
    B->>D: checkOverlap(workspace_id, start_time, end_time)
    D-->>B: перетинів немає
    B->>D: insertBooking(status=pending, hold_expires_at=+10 хв)
    D-->>B: booking_id
    B-->>W: booking_id
    deactivate B
    W->>P: initPayment(booking_id)
    activate P
    P->>D: insertPayment(booking_id, status=pending)
    D-->>P: payment_id
    P->>G: createCheckout(payment_id, amount)
    G-->>P: payment_url
    P-->>W: payment_url
    deactivate P
    W-->>V: payment_url
    deactivate W

    V->>G: payByCard()
    G-->>V: платіж прийнято
    G->>P: handleWebhook(payment_id, succeeded)
    activate P
    P->>D: updatePayment(payment_id, status=succeeded, paid_at)
    D-->>P: ok
    P->>B: confirmBooking(booking_id)
    activate B
    B->>D: getBooking(booking_id)
    D-->>B: status, hold_expires_at
    alt статус pending і hold_expires_at не минув
        B->>D: updateBooking(booking_id, status=confirmed)
        D-->>B: ok
        B-->>P: confirmed
    else утримання вже минуло
        B-->>P: HoldExpired
        Note over B,D: Booking лишається pending, expired ставить expireBooking() з S4
    end
    deactivate B
    P-->>G: 200 OK
    deactivate P

    V->>W: returnFromPayment(booking_id)
    activate W
    loop поки Booking має статус pending
        W->>P: getPaymentStatus(booking_id)
        activate P
        P->>D: getPaymentAndBooking(booking_id)
        D-->>P: статуси Payment і Booking
        P-->>W: статуси Payment і Booking
        deactivate P
    end
    alt Booking має статус confirmed
        W-->>V: підтвердження бронювання (confirmed)
    else Booking має статус expired (HoldExpired)
        W-->>V: повідомлення, що час на оплату минув
    end
    deactivate W
```

## S2. Час уже зайнятий

```mermaid
sequenceDiagram
    actor V as Visitor
    participant W as WebApp
    participant B as BookingService
    participant P as PaymentService
    participant D as Database
    participant G as PaymentGateway

    V->>W: bookWorkspace(workspace_id, start_time, end_time)
    activate W
    W->>B: createBooking(workspace_id, start_time, end_time)
    activate B
    B->>D: getWorkspace(workspace_id)
    D-->>B: is_active = true
    B->>D: checkOverlap(workspace_id, start_time, end_time)
    D-->>B: активні бронювання на цей час
    break є confirmed або непрострочений pending
        B-->>W: SlotUnavailable
        W-->>V: повідомлення вибрати інший час
    end
    B->>D: insertBooking(status=pending, hold_expires_at=+10 хв)
    D-->>B: booking_id
    B-->>W: booking_id
    deactivate B
    W->>P: initPayment(booking_id)
    activate P
    P->>D: insertPayment(booking_id, status=pending)
    D-->>P: payment_id
    P->>G: createCheckout(payment_id, amount)
    G-->>P: payment_url
    P-->>W: payment_url
    deactivate P
    W-->>V: payment_url
    deactivate W
```

## S3. Картку відхилено

```mermaid
sequenceDiagram
    actor V as Visitor
    participant W as WebApp
    participant P as PaymentService
    participant D as Database
    participant G as PaymentGateway

    Note over V,G: Booking (pending) і Payment (pending) вже створені, як у S1
    V->>G: payByCard()
    G-->>V: картку відхилено
    G->>P: handleWebhook(payment_id, failed)
    activate P
    P->>D: updatePayment(payment_id, status=failed)
    D-->>P: ok
    Note over D: Booking не змінюється і лишається pending
    P-->>G: 200 OK
    deactivate P

    V->>W: returnFromPayment(booking_id)
    activate W
    W->>P: getPaymentStatus(booking_id)
    activate P
    P->>D: getPaymentAndBooking(booking_id)
    D-->>P: Payment failed, Booking pending
    P-->>W: Payment failed, Booking pending
    deactivate P
    W-->>V: пропозиція оплатити ще раз
    deactivate W

    opt Visitor повторює оплату, поки hold_expires_at не минув
        V->>W: retryPayment(booking_id)
        activate W
        W->>P: initPayment(booking_id)
        activate P
        P->>D: insertPayment(booking_id, status=pending)
        D-->>P: payment_id
        P->>G: createCheckout(payment_id, amount)
        G-->>P: payment_url
        P-->>W: payment_url
        deactivate P
        W-->>V: payment_url
        deactivate W
    end
```

## S4. Не оплачено за 10 хвилин

```mermaid
sequenceDiagram
    participant H as HoldExpirationWorker
    participant B as BookingService
    participant D as Database

    loop щохвилини
        activate H
        H->>B: findExpiredPending(now)
        activate B
        B->>D: findExpiredPending(now)
        D-->>B: список прострочених booking_id
        B-->>H: список прострочених booking_id
        deactivate B
        opt список не порожній
            loop для кожного booking_id
                H->>B: expireBooking(booking_id)
                activate B
                B->>D: updateBooking(booking_id, status=expired)
                D-->>B: ok
                B-->>H: expired
                deactivate B
            end
        end
        deactivate H
    end
```

## S5. Коворкінг зачинений

```mermaid
sequenceDiagram
    actor V as Visitor
    participant W as WebApp
    participant B as BookingService
    participant P as PaymentService
    participant D as Database
    participant G as PaymentGateway

    V->>W: bookWorkspace(workspace_id, start_time, end_time)
    activate W
    W->>B: createBooking(workspace_id, start_time, end_time)
    activate B
    B->>D: getWorkspace(workspace_id)
    D-->>B: is_active = true
    B->>D: getWorkingHours(workspace_id)
    D-->>B: open_time, close_time
    break інтервал виходить за робочі години
        B-->>W: OutsideWorkingHours
        W-->>V: повідомлення про робочі години
    end
    B->>D: checkOverlap(workspace_id, start_time, end_time)
    D-->>B: перетинів немає
    B->>D: insertBooking(status=pending, hold_expires_at=+10 хв)
    D-->>B: booking_id
    B-->>W: booking_id
    deactivate B
    W->>P: initPayment(booking_id)
    activate P
    P->>D: insertPayment(booking_id, status=pending)
    D-->>P: payment_id
    P->>G: createCheckout(payment_id, amount)
    G-->>P: payment_url
    P-->>W: payment_url
    deactivate P
    W-->>V: payment_url
    deactivate W
```

## S6. Бронювання стик у стик

```mermaid
sequenceDiagram
    actor V as Visitor
    participant W as WebApp
    participant B as BookingService
    participant P as PaymentService
    participant D as Database
    participant G as PaymentGateway

    Note over D: уже є бронювання 11:00-12:00
    V->>W: bookWorkspace(workspace_id, 12:00, 13:00)
    activate W
    W->>B: createBooking(workspace_id, 12:00, 13:00)
    activate B
    B->>D: getWorkspace(workspace_id)
    D-->>B: is_active = true
    B->>D: checkOverlap(workspace_id, 12:00, 13:00)
    Note over B,D: умова перетину: start < existing_end AND end > existing_start
    D-->>B: перетинів немає
    break є перетин
        B-->>W: SlotUnavailable
        W-->>V: повідомлення вибрати інший час
    end
    B->>D: insertBooking(status=pending, hold_expires_at=+10 хв)
    D-->>B: booking_id
    B-->>W: booking_id
    deactivate B
    W->>P: initPayment(booking_id)
    activate P
    P->>D: insertPayment(booking_id, status=pending)
    D-->>P: payment_id
    P->>G: createCheckout(payment_id, amount)
    G-->>P: payment_url
    P-->>W: payment_url
    deactivate P
    W-->>V: payment_url
    deactivate W
```

## S7. Місце неактивне

```mermaid
sequenceDiagram
    actor V as Visitor
    participant W as WebApp
    participant B as BookingService
    participant D as Database

    V->>W: bookWorkspace(workspace_id, start_time, end_time)
    activate W
    W->>B: createBooking(workspace_id, start_time, end_time)
    activate B
    B->>D: getWorkspace(workspace_id)
    D-->>B: is_active = false
    break Workspace.is_active = false
        B-->>W: WorkspaceInactive
        W-->>V: повідомлення, що місце недоступне для бронювання
    end
    Note over W,D: якщо is_active = true, далі перевірки й створення Booking, як у S1
    deactivate B
    deactivate W
```

## S8. Пізній колбек після expired

```mermaid
sequenceDiagram
    participant P as PaymentService
    participant D as Database
    participant G as PaymentGateway

    Note over P,G: Booking уже має статус expired: hold_expires_at минув, expireBooking() з S4 відпрацював
    G->>P: handleWebhook(payment_id, succeeded | failed)
    activate P
    P->>D: updatePayment(payment_id, status=succeeded | failed)
    D-->>P: ok, booking_id
    P->>D: getPaymentAndBooking(booking_id)
    D-->>P: Booking expired
    break Booking має статус expired
        Note over P,D: confirmBooking() не викликається, Booking лишається expired<br/>повернення коштів за пізнього succeeded поза обсягом
        P-->>G: 200 OK
    end
    Note over P,G: якщо Booking ще pending, далі confirmBooking() і 200 OK, як у S1
    deactivate P
```
