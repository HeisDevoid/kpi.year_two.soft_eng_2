# 0002. Результат оплати приходить вебхуком

* Status: accepted
* Date: 2026-12-08

## Considered Options
* A. PaymentService періодично опитує PaymentGateway.
* B. PaymentGateway сам викликає handleWebhook().

## Decision Outcome
Обрано **B**: узгоджується з Лаб 2, де Payment Gateway є актором, бо сам ініціює взаємодію.

### Consequences
* Good: немає зайвих запитів, статус оновлюється одразу.
* Bad: вебхук може прийти після закінчення утримання; confirmBooking() перевіряє hold_expires_at (FR-06).
