# 0001. Результат оплати — через webhook від Payment Gateway, а не polling

* Status: accepted
* Date: 2026-11-13

## Considered Options
* A. BookingService опитує Gateway кожні N секунд.
* B. Gateway надсилає webhook `paymentResult`.

## Decision Outcome
**B**: менше навантаження, швидша реакція; узгоджено з Лаб. 2 (Gateway — актор, бо ініціює взаємодію). Ціна: треба обробляти запізнілі/повторні webhook (див. S3, гілка «Booking уже EXPIRED»).
