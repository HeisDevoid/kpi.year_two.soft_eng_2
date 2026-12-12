# 0002. Доступ до бази лише через BookingRepository, без окремого інтерфейсу

* Status: accepted
* Date: 2026-12-12

## Context and Problem Statement
У шаровому моноліті (ADR 0001) `BookingService` і `PaymentService` читають і записують сутності Лаб 1 `Coworking`, `Workspace`, `Booking` і `Payment`. Для цього використовуються методи з Лаб 3: `getWorkspace()`, `getWorkingHours()`, `checkOverlap()`, `insertBooking()`, `getBooking()`, `updateBooking()`, `insertPayment()`, `updatePayment()`, `getPaymentAndBooking()`, а також `findExpiredPending()` і новий `findFinished()` для `HoldExpirationWorker`. Треба вирішити дві речі:
* де живуть SQL-запити;
* чи залежать сервіси від шару доступу до даних через окремий іменований інтерфейс.

## Decision Drivers
* **Критерій 6 `spec.md`:** сервіси не звертаються до `Database` напряму в обхід `BookingRepository`.
* **Критерій 1 `spec.md`:** доступ до даних є окремим із п'яти шарів.
* **Критерій 3 `spec.md` і Тема 11:** іменовані інтерфейси ставимо лише на зовнішніх і змінних межах (`IBookingApi`, `IPaymentApi`, `IPaymentGateway`, `IWebhookReceiver`). Внутрішні зв'язки моноліту показуємо звичайними залежностями.
* **`spec.md`, «Інтерфейси та внутрішні залежності»:** постачальників усередині одного процесу не підміняємо, заміна СУБД поза обсягом.
* **Критерій 4 `spec.md`:** залежності йдуть згори вниз без циклів: сервіси → репозиторій → база.
* **Трасування:** методи доступу до даних мають і далі простежуватися до Лаб 3–4.

## Considered Options
* **A.** Кожен сервіс сам пише SQL: `BookingService` і `PaymentService` звертаються до `Database` напряму.
* **B.** Окремий шар `BookingRepository` з інтерфейсом `IRepository`. Сервіси залежать від інтерфейсу. Так було в попередній версії цього ADR.
* **C.** Окремий шар `BookingRepository`, від якого сервіси залежать напряму, без окремого інтерфейсу.

## Decision Outcome
Обрано **C**. `BookingRepository` залишається єдиним місцем із SQL, тож критерії 6 і 1 виконано. `BookingService` і `PaymentService` залежать від нього напряму, без `IRepository`.

За Темою 11 інтерфейс окуповується лише там, де постачальника реально можуть замінити. Репозиторій живе в тому самому процесі, що й сервіси, а заміна СУБД поза обсягом `spec.md`. Тому `IRepository` (як і `IDbConnection` між репозиторієм і базою) був би штучним інтерфейсом без другої реалізації, що суперечить критерію 3.

### Consequences
* Good, because увесь SQL зібраний в одному місці, і сервіси не залежать від схеми бази (критерій 6).
* Good, because діаграма простіша: прості стрілки `BookingService → BookingRepository`, `PaymentService → BookingRepository`, `BookingRepository → Database`, без `IRepository` та `IDbConnection`.
* Good, because методи репозиторію не загубилися. Їх розкладено за споживачами в таблиці «Внутрішні залежності» в `component-diagram.md`.
* Bad, because сервіси прив'язані до конкретного класу `BookingRepository`. Щоб ізольовано протестувати сервіси, доведеться мокати конкретний клас або піднімати тестову базу.
* Bad, because один репозиторій обслуговує чотири сутності, і з ростом системи його доведеться розділити.

### Confirmation
У `component-diagram.md` жодна стрілка з шару сервісів не йде в `Database` напряму. Залежності `BookingService → BookingRepository`, `PaymentService → BookingRepository` і `BookingRepository → Database` намальовані простими стрілками без кружечків інтерфейсів. Методи розкладено за споживачами в таблиці «Внутрішні залежності».

## Pros and Cons of the Options

### A. SQL у кожному сервісі
* Good, because це найменше компонентів і немає коду, який лише передає виклики далі.
* Bad, because порушує критерій 6. Запити до `Booking` дублюються в `BookingService` і `PaymentService` (`getPaymentAndBooking()`), а обидва сервіси залежать від схеми бази.
* Bad, because без шару доступу до даних на діаграмі лишається 4 шари замість 5 (критерій 1).

### B. BookingRepository з інтерфейсом IRepository
* Good, because виконує критерій 6.
* Good, because сервіси залежать від абстракції: реалізацію легко підмінити, наприклад моком у тестах.
* Bad, because інтерфейс не має другої реалізації: заміна СУБД поза обсягом, а постачальника в одному процесі не підміняють. Це штучний внутрішній інтерфейс усупереч критерію 3 і Темі 11.
* Bad, because пара `IRepository` + `IDbConnection` дублює на діаграмі те, що вже показує окремий шар, і додає зайві вузли та підписи.

### C. BookingRepository без окремого інтерфейсу
* Good, because виконує критерії 6 і 1 і узгоджується з критерієм 3: інтерфейси є лише на змінних межах.
* Good, because це мінімальна структура для обсягу Лаб 5, а трасування методів збережене в таблиці.
* Bad, because залежність від конкретного класу ускладнює ізольовані unit-тести сервісів.
* Bad, because, якщо заміна сховища колись увійде в обсяг, інтерфейс доведеться виділяти рефакторингом.

## More Information
* **Що змінилося.** Попередня версія цього ADR (2026-12-08) обирала «окремий шар BookingRepository з інтерфейсом IRepository». Після оновлення `spec.md` за Темою 11 `IRepository` і `IDbConnection` прибрано зі `spec.md` і `component-diagram.md`. Рішення про окремий шар доступу до даних не змінилося, зник лише зайвий інтерфейс. Назву файлу збережено.
* **Методи за споживачами:**
  * `BookingService` викликає `getWorkspace()`, `getWorkingHours()`, `checkOverlap()`, `insertBooking()`, `getBooking()`, `updateBooking()`, `findExpiredPending()`, `findFinished()`;
  * `PaymentService` викликає `insertPayment()`, `updatePayment()`, `getPaymentAndBooking()`.
* **Коли переглянути:** якщо в обсяг увійде заміна СУБД або друге сховище, чи знадобляться ізольовані unit-тести сервісів без бази. Тоді варто виділити інтерфейс репозиторію саме на цій межі.
* **Пов'язане:** ADR 0001 (шаровий моноліт), `spec.md` (критерії 1, 3, 4, 6), `component-diagram.md` (таблиця «Внутрішні залежності»).
