# Машина станів Booking

Побудовано за `spec.md`. Паралельність показана двома регіонами всередині `pending`: перша подія, що виводить із `pending`, завершує обидва (див. ADR 0002).

Перевірки `createBooking()` (`OutsideWorkingHours`, `SlotUnavailable`) — передумови до створення `Booking`, тому на діаграмі їх немає. Якщо передумови виконані, `Booking` створюється одразу в `pending` з `hold_expires_at = +10 хв`: це початковий перехід без події.

```mermaid
stateDiagram-v2
    state holdCheck <<choice>>

    [*] --> pending

    state pending {
        [*] --> requestingPayment
        requestingPayment --> awaitingWebhook : initPayment() повернув payment_url
        awaitingWebhook --> paymentFailed : handleWebhook(failed)
        paymentFailed --> requestingPayment : retryPayment() / initPayment()
        requestingPayment --> requestingPayment : таймаут
        --
        [*] --> slotHeld
        slotHeld --> holdTimedOut : after(10 хв) [hold_expires_at настав]
    }

    pending --> holdCheck : handleWebhook(succeeded)
    holdCheck --> confirmed : [hold_expires_at не минув]
    holdCheck --> expired : [інакше] HoldExpired
    pending --> expired : expireBooking() [hold_expires_at минув]
    pending --> cancelled : cancelBooking() [відвідувач]
    confirmed --> cancelled : cancelBooking() [відвідувач, до start_time]
    confirmed --> completed : completeBooking() [end_time < now()]

    expired --> [*]
    cancelled --> [*]
    completed --> [*]
```

## Повідомлення
| Повідомлення | Надсилає | Приймає | Якщо відповіді немає |
|--------------|----------|---------|----------------------|
| `initPayment()` | WebApp | PaymentService | Booking лишається `pending`, оплату можна повторити, поки діє таймер |
| `handleWebhook(succeeded / failed)` | PaymentGateway | PaymentService | таймер доходить до `hold_expires_at`, Booking стає `expired` |
| `retryPayment()` | Visitor | WebApp | необов'язкова дія: без неї процес оплати лишається в `paymentFailed`, а Booking чекає `cancelBooking()` або `expireBooking()` |
| `expireBooking()` | HoldExpirationWorker | BookingService | на наступному запуску (через хвилину) воркер знову знайде прострочене бронювання |
| `completeBooking()` | HoldExpirationWorker | BookingService | на наступному запуску воркер знову знайде бронювання з минулим `end_time` |

## Досяжність і виходи
| Стан | Як потрапити | Вихід |
|------|--------------|-------|
| `pending` | початковий перехід `[*] --> pending` без події (передумови `createBooking()` виконані) | `holdCheck`, `expired`, `cancelled` |
| `holdCheck` (`<<choice>>`, псевдостан) | `handleWebhook(succeeded)` з `pending` | `[hold_expires_at не минув]` → `confirmed`, `[інакше]` → `expired`; guard-и взаємовиключні, `[інакше]` покриває решту, тож тупика немає |
| `confirmed` | з `holdCheck` за `[hold_expires_at не минув]` | `completed`, `cancelled` |
| `expired` | `expireBooking()` з `pending` або з `holdCheck` за `[інакше]` (`HoldExpired`) | кінцевий |
| `cancelled` | скасування з `pending` або `confirmed` | кінцевий |
| `completed` | лише з `confirmed` | кінцевий |
