# Машина станів Booking

Побудовано за `spec.md`. Паралельність показана двома регіонами всередині `pending`: перша подія, що виводить із `pending`, завершує обидва (див. ADR 0002).

Перевірки `createBooking()` — активність місця (`Workspace.is_active == true`, інакше `WorkspaceInactive`), робочі години коворкінгу (інакше `OutsideWorkingHours`) і відсутність перетину слота (інакше `SlotUnavailable`) — передумови до створення `Booking`, тому на діаграмі їх немає. Якщо передумови виконані, `Booking` створюється одразу в `pending` з `hold_expires_at = +10 хв`: це початковий перехід без події.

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
    pending --> cancelled : cancelBooking(reason) [відвідувач] / cancellation_reason = reason
    confirmed --> cancelled : cancelBooking(reason) [відвідувач, до start_time] / cancellation_reason = reason
    confirmed --> completed : completeBooking() [end_time < now()]
    expired --> expired : handleWebhook(succeeded | failed)

    note left of expired
        пізній вебхук: статус лишається expired,
        refund поза обсягом
    end note

    cancelled --> [*]
    completed --> [*]
```

## Повідомлення
| Повідомлення | Надсилає | Приймає | Якщо відповіді немає |
|--------------|----------|---------|----------------------|
| `initPayment()` | WebApp | PaymentService | Booking лишається `pending`, оплату можна повторити, поки діє таймер |
| `handleWebhook(succeeded / failed)` | PaymentGateway | PaymentService | таймер доходить до `hold_expires_at`, Booking стає `expired`; якщо вебхук приходить пізніше, уже в `expired`, — самоперехід `expired --> expired`, статус не змінюється (refund за пізнього `succeeded` поза обсягом) |
| `retryPayment()` | Visitor | WebApp | необов'язкова дія: без неї процес оплати лишається в `paymentFailed`, а Booking чекає `cancelBooking(reason)` або `expireBooking()` |
| `expireBooking()` | HoldExpirationWorker | BookingService | на наступному запуску (через хвилину) воркер знову знайде прострочене бронювання |
| `completeBooking()` | HoldExpirationWorker | BookingService | на наступному запуску воркер знову знайде бронювання з минулим `end_time` |

## Досяжність і виходи
| Стан | Як потрапити | Вихід |
|------|--------------|-------|
| `pending` | початковий перехід `[*] --> pending` без події (передумови `createBooking()` виконані: місце активне, час у робочих годинах, слот вільний) | `holdCheck`, `expired`, `cancelled` |
| `holdCheck` (`<<choice>>`, псевдостан) | `handleWebhook(succeeded)` з `pending` | `[hold_expires_at не минув]` → `confirmed`, `[інакше]` → `expired`; guard-и взаємовиключні, `[інакше]` покриває решту, тож тупика немає |
| `confirmed` | з `holdCheck` за `[hold_expires_at не минув]` | `completed`, `cancelled` |
| `expired` | `expireBooking()` з `pending` або з `holdCheck` за `[інакше]` (`HoldExpired`) | кінцевий статус: в інші стани виходу немає, лише самоперехід на пізній `handleWebhook(succeeded \| failed)` без зміни статусу |
| `cancelled` | `cancelBooking(reason)` з `pending` або з `confirmed` (до `start_time`); у `Booking` записується `cancellation_reason` | кінцевий |
| `completed` | лише з `confirmed` | кінцевий |

У `expired` немає переходу `expired --> [*]`. У UML перехід без тригера — це completion transition: він спрацьовує одразу після входу в стан, тож машина завершилася б, і пізній `handleWebhook()` уже не застав би `expired`, а самоперехід ніколи б не спрацював. Тому `expired` лишається стабільним кінцевим статусом, як і запис у БД, і реагує на пізні вебхуки. `cancelled` і `completed` нічого більше не обробляють, тож переходять у `[*]`.
