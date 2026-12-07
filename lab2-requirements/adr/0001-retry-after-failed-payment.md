# 0001. Після відхиленої оплати бронювання лишається pending

* Status: accepted
* Date: 2026-12-07

## Context and Problem Statement
Що робити з Booking, коли Payment Gateway повертає failed?

## Considered Options
* A. Одразу скасувати Booking і звільнити слот.
* B. Залишити pending і дозволити повторну оплату до hold_expires_at.

## Decision Outcome
Обрано **B**: відвідувач не втрачає місце через одну невдалу спробу, а Payment 1:N з Лаб 1 зберігає історію спроб.

### Consequences
* Good: менше повторних бронювань.
* Bad: слот лишається зайнятим до 10 хв, навіть якщо людина вже не платитиме.
