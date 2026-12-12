# 0002. Результат оплати приходить вебхуком

* Status: accepted
* Date: 2026-12-08

## Context and Problem Statement
Після payByCard() результат оплати (succeeded або failed) знає лише PaymentGateway. Як PaymentService дізнається про нього, щоб оновити Payment і, якщо оплата пройшла, викликати confirmBooking()?

## Decision Drivers
* У Лаб 2 Payment Gateway є актором, тобто сам ініціює взаємодію.
* Утримання триває лише 10 хв, тому Payment і Booking мають оновлюватися одразу після оплати (FR-06, FR-07).
* Не робити зайвих запитів до зовнішнього шлюзу.
* Пізній результат оплати не має підтвердити прострочене бронювання (FR-06).

## Considered Options
* A. PaymentService періодично опитує PaymentGateway.
* B. PaymentGateway сам викликає handleWebhook().

## Decision Outcome
Обрано **B**: узгоджується з Лаб 2, де Payment Gateway є актором, бо сам ініціює взаємодію.

### Consequences
* Good: немає зайвих запитів, статус оновлюється одразу.
* Bad: вебхук може прийти після закінчення утримання; confirmBooking() перевіряє hold_expires_at (FR-06).

### Confirmation
На діаграмах S1 і S3 результат приходить від PaymentGateway як handleWebhook(payment_id, succeeded) або handleWebhook(payment_id, failed). PaymentService звертається до шлюзу лише через createCheckout() під час initPayment() і ніде не питає в нього статус оплати.

## Pros and Cons of the Options

### A. PaymentService опитує PaymentGateway
* Good: PaymentService не потрібна точка входу, відкрита для зовнішнього шлюзу.
* Good: PaymentService сам вирішує, коли і як часто перевіряти статус.
* Bad: багато зайвих запитів до шлюзу, бо більшість перевірок припадає на час, коли оплата ще триває.
* Bad: статус оновлюється лише на наступному опитуванні, а утримання триває всього 10 хв.
* Bad: суперечить Лаб 2, де взаємодію ініціює Payment Gateway.

### B. PaymentGateway викликає handleWebhook()
* Good: Payment і Booking оновлюються одразу після оплати, без зайвих запитів.
* Good: збігається з Лаб 2, де Payment Gateway є актором.
* Bad: вебхук може прийти після закінчення утримання, тому confirmBooking() перевіряє hold_expires_at (FR-06) і в такому разі повертає HoldExpired.
* Bad: handleWebhook() приймає запити ззовні, тому PaymentService має перевіряти, що запит справді надіслав шлюз.

## More Information
* Діаграми S1 і S3 у [sequence-diagrams.md](../sequence-diagrams.md).
* Як про результат дізнається браузер відвідувача: [ADR 0003](0003-webapp-asks-payment-status.md).
