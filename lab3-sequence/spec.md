# spec - Завдання 3: взаємодія (sequence) DeskBook

## Намір
Показати внутрішню взаємодію між компонентами системи DeskBook під час бронювання і оплати місця для всіх 8 сценаріїв з другої лаби.

## Учасники
* Visitor: актор який натискає кнопки на сайті і платить карткою.
* WebApp: фронтенд через який відвідувач вибирає стіл, час і переходить на оплату.
* BookingService: сервіс який перевіряє графік коворкінгу, перетини часу і створює бронювання.
* PaymentService: сервіс який створює платіж, формує лінк на оплату і приймає колбеки від шлюзу.
* Database: база де лежать сутності Coworking, Workspace, Booking і Payment.
* PaymentGateway: зовнішній платіжний шлюз який обробляє картку і шле вебхук.
* HoldExpirationWorker: фоновий воркер який раз на хвилину шукає прострочені бронювання по hold_expires_at.

## Кроки по сценаріях
S1. Успішне бронювання:
* Visitor тисне забронювати в WebApp, той викликає createBooking() у BookingService.
- BookingService перевіряє в Database активність місця (`getWorkspace()`, `is_active = true`), години роботи коворкінгу і чи вільний стіл, записує Booking зі статусом pending (hold_expires_at = +10 хв) і повертає id бронювання.
- WebApp викликає initPayment() в PaymentService, той створює Payment (pending) в Database, викликає createCheckout() у PaymentGateway щоб отримати payment_url і повертає це посилання у WebApp.
* Visitor оплачує в PaymentGateway, шлюз шле вебхук handleWebhook(succeeded) в PaymentService.
* PaymentService оновлює Payment на succeeded і викликає confirmBooking() у BookingService, який міняє статус Booking на confirmed.
- Після повернення зі шлюзу WebApp викликає getPaymentStatus() в PaymentService: якщо бронювання підтверджене (confirmed), показує відвідувачу підтвердження бронювання, а якщо час холду вийшов (HoldExpired / expired), показує повідомлення що час на оплату минув і НЕ показує підтвердження confirmed.

S2. Час вже зайнятий:
* Visitor вибирає час і натискає забронювати в WebApp -> createBooking() в BookingService.
* BookingService робить запит checkOverlap() в Database і знаходить активний confirmed або непросрочений pending на цей стіл.
* BookingService повертає помилку SlotUnavailable, WebApp показує повідомлення вибрати інший час.

S3. Картку відхилили:
* Початок як в S1: створено Booking (pending на 10 хв) і Payment (pending), юзер перейшов на PaymentGateway.
* PaymentGateway відхиляє картку і шле handleWebhook(failed) в PaymentService.
* PaymentService ставить Payment в статус failed, але Booking в Database не чіпає (лишається pending).
* Після повернення зі шлюзу WebApp викликає getPaymentStatus() в PaymentService і пропонує спробувати оплатити ше раз поки не вийшли 10 хв.

S4. Не оплачено за 10 хвилин:
- HoldExpirationWorker запускається по таймеру і викликає findExpiredPending() у BookingService (без прямого доступу до Database), а вже BookingService читає прострочені записи (статус pending і hold_expires_at < now()) з Database.
- Якщо такі записи є, воркер для кожного в циклі викликає expireBooking() у BookingService, який міняє статус на expired у Database щоб звільнити стіл.

S5. Коворкінг зачинений:
* Visitor відправляє запит через WebApp -> createBooking() в BookingService.
* BookingService бере open_time і close_time коворкінгу з Database, бачить що вибраний слот виходить за робочі години.
* BookingService одразу відхиляє запит з помилкою OutsideWorkingHours без створення запису в базі.

S6. Бронювання стик в стик:
* На столі вже є бронювання 11:00-12:00, інший Visitor вибирає 12:00-13:00 в WebApp -> createBooking().
* BookingService перевіряє перетини в Database за строгою нерівністю (start < existing_end AND end > existing_start), конфлікту немає.
* Далі йде стандартне створення Booking (pending) і перехід до оплати як в S1.

S7. Місце неактивне:
- Visitor вибирає місце і натискає забронювати в WebApp -> createBooking() в BookingService.
- BookingService перевіряє Workspace в Database і бачить, що `is_active = false`.
- BookingService одразу відхиляє запит з помилкою WorkspaceInactive без перевірки слотів і без створення Booking у базі, WebApp повідомляє що місце недоступне для бронювання.

S8. Пізній колбек після expired:
- Бронювання вже має статус `expired` (час `hold_expires_at` минув), коли зовнішній PaymentGateway надсилає handleWebhook(succeeded | failed) у PaymentService.
- PaymentService оновлює статус Payment у Database (`succeeded` або `failed`), перевіряє статус Booking (через getBooking() у BookingService або читання з Database), бачить що статус уже `expired`, і НЕ викликає confirmBooking() — статус Booking залишається `expired` (повернення коштів у разі пізнього `succeeded` поза обсягом).
## Критерії прийняття
1. На кожен із 8 сценаріїв (S1-S8) зроблена окрема sequence-діаграма.
2. У кожній діаграмі є хоча б один фрагмент alt, opt, loop або break; ранні виходи з помилкою у S2, S5, S6 і S7 оформлені через фрагмент break до створення бронювання, після якого йде стандартний потік створення бронювання та оплати; у S1–S6 розглядається активне робоче місце (`is_active = true`), а випадок `is_active = false` винесено в S7.
3. Смуги активності (activation bars) не обриваються посеред гілок і коректно закриваються після повернення результату.
4. Назви всіх повідомлень написані як методи (createBooking(), checkOverlap(), handleWebhook() і тд) без абстрактних фраз.
5. Учасники, сутності та статуси (pending, confirmed, expired, succeeded, failed) повністю збігаються з Лаб 1 і Лаб 2.
6. На кожен синхронний виклик є відповідь (пунктирна стрілка повернення) або явна обробка помилки.
7. Діаграми написані на Mermaid і нормально рендеряться без накладання тексту.

## Поза обсягом
* Авторизація юзера і перевірка JWT токенів перед бронюванням не показується на діаграмах.
* Відправка листів на пошту або смс після оплати і повернення грошей (refunds) відкладені на наступну ітерацію.
