# spec - Завдання 4: процес / поведінка DeskBook

## Намір
Показати життєвий цикл бронювання Booking у сервісі DeskBook від моменту запиту користувача до фінального стану.

## Обрана форма і чому
Обираю машину станів (State Machine Diagram), бо в нас в Лаб 1 вже закладені чіткі статуси сутності Booking (`pending`, `confirmed`, `expired`, `cancelled`, `completed`) і головне тут показати правила переходів між ними залежно від оплати, таймера та дій юзера.

## Стани і переходи
- Передумова створення (до початку життєвого циклу `Booking`): коли відвідувач викликає `createBooking()`, `BookingService` перевіряє активність місця (`Workspace.is_active == true`), робочі години коворкінгу (`open_time`..`close_time`) і відсутність перетину слота. Якщо місце неактивне (`WorkspaceInactive`), коворкінг зачинений (`OutsideWorkingHours`) або час зайнятий (`SlotUnavailable`), запит відхиляється до створення `Booking`, тому ці відмови не є переходами машини станів.
- Початковий стан `[*]` -> `pending`: коли передумови виконані, створюється `Booking` у статусі `pending` з `hold_expires_at = +10 хв` (початковий перехід без події).
- Усередині `pending` (гілка оплати): `handleWebhook(failed)` від PaymentGateway переводить процес оплати у стан `paymentFailed` (бронювання лишається в `pending`, але нова оплата автоматично не стартує). Якщо відвідувач сам вирішує повторити оплату (`retryPayment()` / повторний `initPayment()`), процес повертається в `requestingPayment`; якщо ні, бронювання чекає на `cancelBooking()` або `expireBooking()`.
* `pending` -> `pending` (петля): PaymentGateway повертає failed, платіж фіксується як failed, але бронювання не падає і юзер може оплатити ше раз поки не вийшли 10 хвилин.
- `pending` -> розгалуження `<<choice>>` по події `handleWebhook(succeeded)`: якщо `[hold_expires_at не минув]`, `BookingService` підтверджує бронювання (`confirmed`); `[інакше]` (час холду вже минув, `HoldExpired`) — підтвердження відхиляється і `Booking` переходить у `expired` (повернення коштів поза обсягом).
* `pending` -> `expired` (фінальний стан): минає 10 хвилин без успішної оплати, HoldExpirationWorker викликає `expireBooking()`.
- `expired` -> `expired` (самоперехід на пізній вебхук): якщо `handleWebhook(succeeded | failed)` надходить уже після переходу в `expired`, статус `Booking` залишається `expired` (повернення коштів у разі пізнього `succeeded` поза обсягом).
- `pending` -> `cancelled` (фінальний стан): відвідувач скасовує своє неоплачене бронювання до оплати — викликається `cancelBooking(reason)`, у `Booking` зберігається необов'язковий атрибут `cancellation_reason` (критерій 8 Лаб 1).
- `confirmed` -> `cancelled` (фінальний стан): відвідувач скасовує своє вже підтверджене бронювання до початку слота — викликається `cancelBooking(reason)`, у `Booking` фіксується `cancellation_reason` (повернення коштів поза обсягом).
* `confirmed` -> `completed` (фінальний стан): настає час завершення бронювання (end_time < now()), HoldExpirationWorker викликає `completeBooking()` у BookingService.

## Повідомлення
* `initPayment()` / посилання на оплату: відправляє WebApp до PaymentService, приймає PaymentService. Якщо відповіді немає (таймаут шлюзу), бронювання лишається в pending і користувач може повторити оплату поки діє таймер.
* `handleWebhook(succeeded | failed)`: надсилає зовнішній PaymentGateway, приймає PaymentService. Якщо вебхук не прийшов за 10 хвилин, спрацьовує таймер і бронювання переходить у `expired`.
* `expireBooking()`: надсилає HoldExpirationWorker, приймає BookingService. Якщо воркер пропустив цикл або впав, на наступному запуску через хвилину він все одно знайде прострочений `hold_expires_at` і переведе стан у `expired`.
* `completeBooking()`: надсилає HoldExpirationWorker, приймає BookingService. Якщо відповіді немає, на наступному запуску воркер знову знайде бронювання з минулим `end_time`.

## Паралельні гілки
Під час перебування бронювання в стані `pending` працюють два паралельні регіони всередині `pending`:
* Гілка 1 (Очікування оплати): система чекає дії відвідувача на PaymentGateway і приходу `handleWebhook()`.
- Гілка 2 (Термін утримання слота): починається в стані `slotHeld` (10-хвилинний холд активний) і по події часу `after(10 хв)` (`hold_expires_at` настав) переходить у стан `holdTimedOut` (час на оплату вийшов, бронювання очікує переведення в `expired` через `expireBooking()` від `HoldExpirationWorker`).

## Критерії прийняття
1. Використана одна діаграма (State Machine) на Mermaid, яка коректно рендериться.
2. Є розгалуження `<<choice>>` із взаємовиключними guard'ами та гілкою `[інакше]` (перевірка `hold_expires_at` при `handleWebhook(succeeded)`) та мінімум одна паралельна гілка всередині `pending`.
3. Показані повідомлення між учасниками (`handleWebhook()`, `expireBooking()`) із реакцією на відповідь і на її відсутність (таймаут).
4. Немає тупикових або недосяжних станів: у кожен стан можна потрапити з початкового, і з кожного проміжного стану є вихід у фінальний (`confirmed` -> `completed`/`cancelled`, `expired`, `cancelled`).
5. Назви станів, атрибутів і методів повністю збігаються з Лаб 1, Лаб 2 і Лаб 3 (`pending`, `confirmed`, `expired`, `cancelled`, `completed`, `Workspace.is_active`, `cancellation_reason`, `cancelBooking()`).
6. Перехід у `completed` можливий тільки зі стану `confirmed`, але не з `pending` чи `expired`.

## Поза обсягом
- Процес повернення коштів (refund) після скасування підтвердженого бронювання `confirmed` -> `cancelled` або після пізнього вебхуку `succeeded` у стані `expired` не моделюється.
* Відправка email або push-сповіщень при зміні статусів відкладена на наступну ітерацію.
