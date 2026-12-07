# 0003. WebApp сам запитує статус оплати

* Status: accepted
* Date: 2026-12-08

## Context and Problem Statement
Результат оплати приходить вебхуком на сервер. Як про нього дізнається браузер відвідувача?

## Considered Options
* A. Сервер надсилає подію в браузер (WebSocket або SSE).
* B. WebApp після повернення зі шлюзу викликає getPaymentStatus().

## Decision Outcome
Обрано **B**: простіше, не потрібне постійне з'єднання.

### Consequences
* Good: працює і після перезавантаження сторінки.
* Bad: поки вебхук не прийшов, WebApp повторює запит.
