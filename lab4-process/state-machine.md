# Машина станів Booking

Побудовано за `spec.md`. Паралельність показана двома регіонами всередині `pending`: перша подія, що виводить із `pending`, завершує обидва (див. ADR 0002).

```mermaid
stateDiagram-v2
    state check <<choice>>

    [*] --> check : createBooking()
    check --> [*] : [зачинено] OutsideWorkingHours
    check --> [*] : [час зайнятий] SlotUnavailable
    check --> pending : [вільно] hold_expires_at = +10 хв

    state pending {
        [*] --> requestingPayment
        requestingPayment --> awaitingWebhook : initPayment() повернув payment_url
        requestingPayment --> requestingPayment : немає відповіді, повторити
        awaitingWebhook --> requestingPayment : handleWebhook(failed), повторна оплата
        --
        [*] --> holdTimer
        holdTimer --> holdTimer : щохвилини, hold_expires_at не минув
    }

    pending --> confirmed : handleWebhook(succeeded) [hold_expires_at не минув]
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
| `expireBooking()` | HoldExpirationWorker | BookingService | на наступному запуску (через хвилину) воркер знову знайде прострочене бронювання |
| `completeBooking()` | HoldExpirationWorker | BookingService | на наступному запуску воркер знову знайде бронювання з минулим `end_time` |

## Досяжність і виходи
| Стан | Як потрапити | Вихід |
|------|--------------|-------|
| `pending` | вільний слот у робочі години | `confirmed`, `expired`, `cancelled` |
| `confirmed` | успішний вебхук вчасно | `completed`, `cancelled` |
| `expired` | минув `hold_expires_at` | кінцевий |
| `cancelled` | скасування з `pending` або `confirmed` | кінцевий |
| `completed` | лише з `confirmed` | кінцевий |
