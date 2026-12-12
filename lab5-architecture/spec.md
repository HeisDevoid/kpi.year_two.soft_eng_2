# spec - Завдання 5: архітектура (component diagram) DeskBook

## Намір
Показати компоненти основного потоку бронювання та оплати системи DeskBook (сценарії S1–S6 Лаб 3 і життєвий цикл `Booking` із Лаб 4) по шарах, ключові інтерфейси та межу системи.

## Компоненти
Обраний стиль архітектури — **шаровий моноліт (Layered Monolith)** із п'ятьма горизонтальними шарами (UI, API, сервіси, доступ до даних, база) без вертикального поділу на автономні доменні модулі:
* WebApp (UI шар): фронтенд у браузері, через який відвідувач вибирає стіл, створює бронювання і дивиться статус оплати.
* BackendAPI (API шар): приймає HTTP запити від WebApp і вебхуки від платіжного шлюзу та маршрутизує їх у потрібні сервіси.
* BookingService (сервісний шар): бізнес-логіка створення, підтвердження, скасування і завершення бронювань.
* PaymentService (сервісний шар): створення платежів, перевірка статусу оплати і обробка вебхуків від шлюзу.
* HoldExpirationWorker (фоновий компонент у бекенді): запускається по розкладу раз на хвилину всередині бекенд-застосунку і перевіряє прострочені бронювання та закінчення візитів.
* BookingRepository (шар доступу до даних): читає та зберігає сутності Coworking, Workspace, Booking і Payment в базі, щоб сервіси не ходили в SQL напряму.
* Database (шар даних): реляційна база даних DeskBook.

## Інтерфейси (хто надає, хто використовує)
* `IBookingApi` (методи `createBooking()`, `cancelBooking()`): надає BackendAPI, використовує WebApp.
* `IPaymentApi` (методи `initPayment()`, `getPaymentStatus()`): надає BackendAPI, використовує WebApp.
* `IWebhookReceiver` (метод `handleWebhook()`): надає BackendAPI, використовує зовнішній PaymentGateway.
* `IBookingService` (методи `createBooking()`, `confirmBooking()`, `expireBooking()`, `completeBooking()`, `cancelBooking()`, `findExpiredPending()`, `findFinished()`): надає BookingService, використовують BackendAPI, PaymentService та HoldExpirationWorker.
* `IPaymentService` (методи `initPayment()`, `getPaymentStatus()`, `handleWebhook()`): надає PaymentService, використовує BackendAPI.
* `IRepository` (методи `getWorkingHours()`, `checkOverlap()`, `getBooking()`, `insertBooking()`, `updateBooking()`, `insertPayment()`, `updatePayment()`, `getPaymentAndBooking()`, `findExpiredPending()`, `findFinished()`): надає BookingRepository, використовують BookingService та PaymentService.
* `IPaymentGateway` (метод `createCheckout()`): надає зовнішній PaymentGateway, використовує PaymentService, щоб отримати посилання на оплату.
* `IDbConnection` (SQL запити): надає Database, використовує BookingRepository.

## Зовнішні інтеграції і межа системи
* Усі 7 компонентів вище (WebApp, BackendAPI, BookingService, PaymentService, HoldExpirationWorker, BookingRepository, Database) знаходяться всередині межі системи DeskBook.
- Зовні межі системи є один зовнішній сервіс — `PaymentGateway` (платіжний шлюз). Взаємодія через межу системи оформлена двома окремими портами:
  - вихідний порт `payment out`: `PaymentService` викликає зовнішній інтерфейс `IPaymentGateway` (`createCheckout()`);
  - вхідний порт `webhook in`: `PaymentGateway` надсилає асинхронний вебхук на інтерфейс `IWebhookReceiver` (`handleWebhook()`), який надає `BackendAPI`.
- Такий поділ на порти відокремлює зовнішній асинхронний вебхук від внутрішніх односпрямованих залежностей між компонентами DeskBook (усередині системи циклів немає).

## Критерії прийняття
1. На діаграмі компонентів є всі 5 шарів (UI, API, сервіси, доступ до даних, база) і кожен компонент має привязку до Лаб 3-4 або пояснення навіщо він.
2. Чітко позначена межа системи DeskBook із портами `payment out` та `webhook in`, а `PaymentGateway` винесений за її межі.
3. Кожна залежність між компонентами оформлена через названий інтерфейс (надання/використання, кружечок і гніздо або підписані стрілки) з методами з Лаб 3-4. Нові тут лише `createCheckout()` і `findFinished()`, а `IDbConnection` це SQL запити.
4. Усередині межі системи залежності односпрямовані зверху вниз (від споживача до постачальника) без циклів; асинхронний вхідний вебхук від `PaymentGateway` винесено окремо через зовнішній порт `webhook in`.
5. Немає хаотичного перетину ліній, діаграма легко читається.
6. Сервіси не звертаються до Database напряму в обхід BookingRepository.

## Поза обсягом
* Авторизація, реєстрація та перевірка JWT токенів.
* Інфраструктура розгортання (Docker, балансувальники, CDN, реплікація бази) і масштабування.
* Відправка email або push-сповіщень.
- Перегляд коворкінгів та вільних місць (`UC1`), фільтрація за зручностями (`UC4`), відгуки відвідувачів (`UC6`/`UC8`) та адміністрування коворкінгів (`UC7`), а також пов'язані з ними сутності Лаб 1 (`User`, `Amenity`, `Review`) — для цієї архітектурної ітерації обмежено основним потоком бронювання й оплати.
- Міжлабні розбіжності у діаграмах послідовності Лаб 3 (`findExpiredPending()` у S4 та `createCheckout()` у S1/S3) виправлено в окремій гілці `lab3-sequence` (PR #3).
