# Машина станів Booking (деталізує UC2)

Обрана форма — **state machine** (Mermaid `stateDiagram-v2`): життєвий цикл бронювання складається зі станів і подій,
а не з потоку робіт між ролями (див. ADR 0001).

```mermaid
stateDiagram-v2
    [*] --> Validating : createBooking(request)

    state check <<choice>>
    Validating --> check
    check --> Rejected : [слот зайнятий] SLOT_TAKEN
    check --> Rejected : [поза робочими годинами] OUT_OF_HOURS
    check --> Pending : [слот вільний] holdExpiresAt = now + 10 хв

    Pending --> AwaitingPayment : /sendPaymentRequest до PaymentGateway
    AwaitingPayment --> Confirming : paymentResult(SUCCEEDED)
    AwaitingPayment --> Cancelled : paymentResult(DECLINED)
    AwaitingPayment --> Expired : timeout(holdExpiresAt) — відповіді немає

    state fork_confirm <<fork>>
    state join_confirm <<join>>
    Confirming --> fork_confirm : generateAccessCode
    fork_confirm --> EmailSent : sendConfirmationEmail
    fork_confirm --> UiNotified : notifyUi(bookingConfirmed)
    EmailSent --> join_confirm
    UiNotified --> join_confirm
    join_confirm --> Confirmed

    Confirmed --> Completed : endAt досягнуто
    Confirmed --> Cancelled : cancelBooking(member) [до startAt]

    Rejected --> [*]
    Cancelled --> [*]
    Expired --> [*]
    Completed --> [*]
```

## Повідомлення (обов'язкова вимога курсу)
| Повідомлення | Хто надсилає | Хто приймає | Що, якщо відповіді немає |
|--------------|--------------|-------------|--------------------------|
| `sendPaymentRequest` | BookingService/PaymentService | PaymentGateway | через 10 хв `timeout(holdExpiresAt)` → Expired, слот звільняється |
| `paymentResult(SUCCEEDED/DECLINED)` | PaymentGateway | PaymentService | запізніла відповідь після Expired ігнорується |
| `sendConfirmationEmail` | BookingService | NotificationService | до 3 повторів; невдача не змінює Confirmed |
| `notifyUi` | BookingService | WebUI | показується при наступному завантаженні |

## Відповідність станів ER та вимогам
| Стан діаграми | Booking.status в ER | Вимога |
|---------------|--------------------|--------|
| Pending, AwaitingPayment | PENDING | FR-4, FR-5 |
| Confirming, Confirmed | CONFIRMED | FR-6, FR-7 |
| Cancelled | CANCELLED | FR-8 |
| Expired | EXPIRED | FR-9 |
| Completed | COMPLETED | — (додатково до Лаб. 2, див. аудит) |
| Validating, Rejected | (не зберігаються; запит відхилено до створення Booking) | FR-1, FR-2, FR-3 |

## Відповідність Sequence (Лаб. 3)
paymentResult/onPaymentResult = S1/S3; expireHolds/timeout = S4; паралельна гілка email ‖ UI = блок `par` у S1;
SLOT_TAKEN/OUT_OF_HOURS = S2/S5.
