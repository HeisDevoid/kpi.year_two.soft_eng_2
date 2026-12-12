# DEFENSE - Завдання 4: Процес / поведінка (State Machine) DeskBook

**1. Як я працював з AI:**
На старті AI ще до написання `spec.md` згенерував чернетку машини станів у `lab4-draft` (`eaf94a0`). Далі я написав `spec.md` (`24a687c`), а Claude побудував `state-machine.md` та два ADR (`d3880c2`). На першій ітерації три прогалини (fork/join замість ортогональних регіонів, скасування адміном і відсутній `completeBooking()`) знайшов AI і оновив `spec.md` (`99db198`) та діаграму (`d10f6a4`). Після зауважень я сам перевірив `state-machine.md` по правилам UML та узгодженості з Лаб 1-3, вніс виправлення окремими комітами в `spec.md` і передав AI на оновлення (`ai/01-prompt.md`, `ai/02-audit-fixes.md`, `ai/03-review-fixes.md`).

**2. Розбіжності які виправив після перевірки:**

| # | Що було не так (проти спеки та інших лаб) | Коміт у `spec.md` | Коміт діаграми | Що змінилось |
| - | ----------------------------------------- | ----------------- | -------------- | ------------ |
| 1 | На початковому переході `[*] --> check` стояла подія, а відмови до створення `Booking` моделювалися як стани з перетинними guard-ами | `0c3da6e`, `172af8d` | `9e72db1` | Зробили чистий перехід `[*] --> pending` без події, винесли відмови у передумови `createBooking()` і додали `holdCheck <<choice>>` на `handleWebhook(succeeded)` |
| 2 | Другий ортогональний регіон `holdTimer` складався з одного стану з петлею "щохвилини" | `000d9a7` | `d395f34` | Замінили на двостанний регіон утримання слота: `slotHeld` -> `holdTimedOut` по події `after(10 хв) [hold_expires_at настав]` |
| 3 | `handleWebhook(failed)` одразу повертав у `requestingPayment`, а пізній вебхук після `expired` не був показаний | `953afb1`, `01f05e4`, `0b9db84` | `c9da4f6`, `9b92754` | Додали `paymentFailed` з переходом `retryPayment()` за ініціативою юзера, самоперехід `expired --> expired` і прибрали completion-стрілку `expired --> [*]` |
| 4 | Під час фінальної перевірки AI вказав що бракує перевірки `Workspace.is_active` у передумовах та запису `cancellation_reason` | `a9e88e6` | `71dd153` | Додали відмову `WorkspaceInactive` до передумов `createBooking()` та фіксацію `cancellation_reason` при `cancelBooking(reason)` (критерій 8 Лаб 1) |

Окремо дописали обидва ADR (`adr/0001-state-machine.md`, `adr/0002-orthogonal-regions.md`) до повного формату MADR (`ebbc235`).

**3. Ключові рішення:**
- **Машина станів замість Activity чи BPMN (`adr/0001-state-machine.md`):** сутність `Booking` з Лаб 1 має 5 чітких статусів (`pending`, `confirmed`, `expired`, `cancelled`, `completed`), і головне завдання - зафіксувати дозволені переходи та умови. Відсутність доріжок ролей закрили таблицею повідомлень.
- **Ортогональні регіони всередині `pending` (`adr/0002-orthogonal-regions.md`):** паралельно відстежуються процес оплати (`requestingPayment` -> `awaitingWebhook` -> `paymentFailed`) та вікно утримання слота (`slotHeld` -> `holdTimedOut`). Вихідні переходи зі складеного стану `pending` (`expireBooking()`, `cancelBooking(reason)`, `handleWebhook(succeeded)`) завершують обидва регіони без тупиків.

**4. Перевірка:**
Вручну перевірив `state-machine.md`: початковий перехід `[*] --> pending` без події; `holdCheck <<choice>>` має взаємовиключні умови з гілкою `[інакше]`; усі 5 статусів досяжні, `completed` досяжний тільки з `confirmed`, а фінальні статуси не мають переходів в інші стани; назви методів, полів (`Workspace.is_active`, `cancellation_reason`) і статусів сходяться з Лаб 1-3; діаграма рендериться в Mermaid без накладання підписів.
