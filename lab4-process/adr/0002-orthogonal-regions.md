# 0002. Паралельні регіони всередині pending, а не fork/join

* Status: accepted
* Date: 2026-12-08

## Context and Problem Statement
Поки `Booking` у `pending`, одночасно йдуть два незалежні процеси:
* оплата: запит посилання, очікування вебхука, невдала оплата і необов'язковий повтор;
* утримання слота: 10 хвилин до `hold_expires_at`.

Вийти з `pending` можна по першій із подій: `handleWebhook(succeeded)`, `expireBooking()` від HoldExpirationWorker або `cancelBooking(reason)` від відвідувача. Як показати цю паралельність на машині станів так, щоб перша подія виходу одразу переводила `Booking` далі, не чекаючи іншої гілки?

## Decision Drivers
* Перша подія виходу з `pending` має одразу переводити `Booking` у `confirmed`, `expired` або `cancelled` (розділ «Стани і переходи» в `spec.md`).
* Кожен аспект має власні стани: оплата — `requestingPayment`, `awaitingWebhook`, `paymentFailed`; утримання — `slotHeld`, `holdTimedOut` (розділи «Стани і переходи» і «Паралельні гілки» в `spec.md`).
* Невдала оплата не завершує `pending`: повтор — необов'язкова дія відвідувача, як у S3 Лаб 3.
* Потрібна мінімум одна паралельна гілка всередині `pending` (критерій 2).
* Нотація має рендеритися в Mermaid `stateDiagram-v2` (критерій 1).

## Considered Options
* A. fork/join
* B. Два ортогональні регіони в складеному стані `pending`

## Decision Outcome
Обрано **B**: вихід зі складеного стану завершує всі його регіони, і це відповідає поведінці «хто перший».

Регіони в `state-machine.md`:
* Регіон оплати: `requestingPayment` → `awaitingWebhook` по `initPayment()`, `awaitingWebhook` → `paymentFailed` по `handleWebhook(failed)`, `paymentFailed` → `requestingPayment` по необов'язковому `retryPayment() / initPayment()`, самоперехід `requestingPayment` по таймауту.
* Регіон утримання: `slotHeld` → `holdTimedOut` по `after(10 хв) [hold_expires_at настав]`.
* Виходи від межі `pending`: `handleWebhook(succeeded)` → `<<choice>>` `holdCheck` (`[hold_expires_at не минув]` → `confirmed`, `[інакше]` → `expired`), `expireBooking()` → `expired`, `cancelBooking(reason)` → `cancelled` (із записом `cancellation_reason`).

### Consequences
* Good: `handleWebhook(succeeded)`, `expireBooking()` і `cancelBooking(reason)` виводять із `pending` одразу, незалежно від того, у якому стані інший регіон.
* Good: після `handleWebhook(failed)` регіон оплати чекає в `paymentFailed`, а регіон утримання тим часом іде до `holdTimedOut`.
* Good: випадок, коли оплата прийшла вже після холду, але до `expireBooking()` (регіон утримання в `holdTimedOut`), закриває `holdCheck`: guard `[інакше]` веде в `expired`.
* Bad: `holdTimedOut` лише фіксує, що час вийшов. Сам вихід у `expired` робить `expireBooking()` від воркера, тож статус у БД може відставати до хвилини (ADR 0001 Лаб 3).
* Bad: у `holdTimedOut` і `paymentFailed` без повтору немає власного вихідного переходу всередині регіону. Вихід — лише переходи від межі `pending`, і це треба пояснювати, щоб ці стани не вважали тупиками.

## Pros and Cons of the Options

### A. fork/join
* Good: звична нотація паралельності, Mermaid підтримує `<<fork>>` і `<<join>>`.
* Bad: join чекає завершення **всіх** гілок, тобто і оплати, і утримання. Бронювання не підтвердилося б до кінця 10 хвилин.
* Bad: щоб вийти до join, довелося б малювати переходи з окремих гілок повз нього, а це суперечить семантиці fork/join.

### B. Два ортогональні регіони в складеному стані `pending`
* Good: за UML перехід від межі складеного стану завершує всі активні регіони — це і є «хто перший».
* Good: кожен регіон має свої стани, тож видно і невдалу оплату з необов'язковим повтором, і момент закінчення холду (`holdTimedOut`).
* Good: Mermaid рендерить регіони через `--` усередині `state pending { }`.
* Bad: переходи назовні виходять від рамки `pending`, а не від конкретного підстану, тож з діаграми не видно, з яких підстанів спрацьовує кожна подія — це пояснено текстом.

## More Information
* Початково `spec.md` описувала паралельність як fork/join; формулювання в spec уточнено на регіони.
* Регіон утримання спершу був одним станом `holdTimer` із петлею щохвилини і не моделював окремого аспекту. Його замінено на `slotHeld` → `holdTimedOut` за оновленим розділом «Паралельні гілки» в `spec.md`.
* Пізній `handleWebhook()` уже після `expired` обробляється самопереходом `expired --> expired` поза `pending` і цього рішення не стосується.
