# 0001. Прострочені бронювання переводить фоновий воркер через BookingService

* Status: accepted
* Date: 2026-12-08

## Context and Problem Statement
Booking створюється зі статусом pending і hold_expires_at = +10 хв (S1). Якщо за цей час оплата не пройшла, Booking треба перевести в expired і звільнити стіл (FR-09, сценарій S4). Хто і коли це робить і як він отримує дані, якщо за архітектурою HoldExpirationWorker не має прямого доступу до Database?

## Decision Drivers
* Статус у базі має ставати expired сам, без дій відвідувача чи адміна (FR-09).
* Прострочений pending не має блокувати слот для нових бронювань (FR-01).
* Статус Booking змінює лише BookingService, як confirmBooking() у S1, щоб правила переходів були в одному місці.
* HoldExpirationWorker не має прямого доступу до Database ні на читання, ні на запис (spec, S4).

## Considered Options
* A. Ледача перевірка: статус міняється, коли хтось звертається до слота.
* B. HoldExpirationWorker раз на хвилину сам читає прострочені pending з Database і записує туди expired.
* C. HoldExpirationWorker раз на хвилину викликає findExpiredPending() і expireBooking() у BookingService, а з Database працює лише BookingService.

## Decision Outcome
Обрано **C**: статус у базі стає expired без дій користувача, а воркер взагалі не ходить у Database напряму. І пошук прострочених записів (findExpiredPending()), і зміна статусу (expireBooking()) ідуть через BookingService.

### Consequences
* Good: адмін і звіти бачать актуальні статуси.
* Good: статус Booking змінює лише BookingService (confirmBooking() у S1, expireBooking() у S4), а воркер не залежить від схеми бази.
* Bad: статус може оновитися з затримкою до 1 хв. Слот це не блокує, бо перевірка перетинів рахує лише непрострочені pending (FR-01).
* Bad: якщо вебхук прийшов уже після кінця утримання (гілка HoldExpired у S1), WebApp покаже відвідувачу, що час на оплату минув, лише коли воркер поставить expired, тобто із затримкою до 1 хв.

### Confirmation
На діаграмі S4 між HoldExpirationWorker і Database немає жодного повідомлення. Воркер викликає тільки findExpiredPending() і expireBooking() у BookingService, а запити findExpiredPending() і updateBooking() до Database робить BookingService.

## Pros and Cons of the Options

### A. Ледача перевірка при зверненні до слота
* Good: не потрібен окремий фоновий процес і розклад.
* Good: у момент звернення статус точний, без затримки.
* Bad: поки до слота ніхто не звернувся, у базі лишається pending, тож адмін і звіти бачать застарілі статуси.
* Bad: перевірку протермінування треба повторювати в кожному місці читання (checkOverlap(), getPaymentStatus(), звіти).

### B. Воркер сам читає і пише Database
* Good: найменше викликів: один запит на пошук і один update на кожен запис.
* Bad: статус Booking змінюється в обхід BookingService, тому правила переходів розходяться між двома місцями.
* Bad: воркер отримує прямий доступ до бази і залежить від її схеми, хоча за архітектурою такого доступу в нього немає.
* Bad: статус оновлюється з затримкою до 1 хв.

### C. Воркер через BookingService
* Good: статус у базі стає expired без дій користувача.
* Good: увесь доступ до Booking іде через BookingService, тому перехід pending → expired описаний в одному місці разом із pending → confirmed.
* Good: воркер не залежить від схеми бази.
* Bad: у BookingService з'являється окремий метод findExpiredPending() лише для воркера, і кожна перевірка проходить через додатковий виклик між воркером і сервісом.
* Bad: статус оновлюється з затримкою до 1 хв.

## More Information
* Сценарій S4 у [spec.md](../spec.md) і діаграма S4 у [sequence-diagrams.md](../sequence-diagrams.md).
* Ті самі методи findExpiredPending() і expireBooking() є в інтерфейсі IBookingService у Лаб 5.
