# Лог правок після рев'ю AI-CHECK — Завдання 5 (12.12.2026)

Запити на правки після рев'ю та підсумки змін, які вніс AI.

---

## Правки 12.12.2026 після оновлення spec

На ці розбіжності першим вказав AI у перевірці, що передувала цьому запиту.

### Користувач · 12.12.2026

````text
Онови технічні артефакти після моїх правок у spec.md:
1) У гілці lab3-sequence:
   - у lab3-sequence/README.md виправ «Діаграми S1–S6» на «Діаграми S1–S8»;
   - у lab3-sequence/sequence-diagrams.md додай виклик getWorkspace() до Database (перевірка is_active = true) у S1, S2, S5 і S6 перед перевіркою робочих годин, щоб порядок перевірок збігався з S7 і Лаб 4; перевір рендер Mermaid.
2) У гілці lab5-architecture:
   - онови lab5-architecture/component-diagram.md (таблицю внутрішніх залежностей та таблицю трасування S1–S8) і lab5-architecture/adr/0002-repository-layer.md: додай getWorkspace() у BookingRepository і заміни cancelBooking() на cancelBooking(reason); перевір рендер Mermaid.
3) У гілці lab2-requirements:
   - у lab2-requirements/requirements.md перепиши FR-10 за шаблоном EARS WHEN (замість IF Visitor...) так само, як FR-09.
4) Допиши ці точкові зміни у відповідні ai/03-review-fixes.md, DEFENSE.md і spec.md не чіпай, закоміть кожну гілку з трейлером Co-Authored-By і покажи хеші нових комітів. Не пуш і не мерж.
````

### Підсумок змін (склав AI разом із комітом; це не повідомлення з чату)

- `component-diagram.md`:
  - у таблицях «Інтерфейси» і «Внутрішні залежності» `cancelBooking()` замінено на `cancelBooking(reason)`;
  - у залежність `BookingService → BookingRepository` додано `getWorkspace()`;
  - посилання на сценарії в таблицях «Внутрішні залежності» і «Трасування до попередніх лаб» оновлено до S1–S8: S7 у `WebApp`, `BookingService` і `BackendAPI → BookingService`, S8 у `PaymentService`, а S2 і S5 у `PaymentService`, бо там після `break` іде `initPayment()`;
  - в абзаці «Поза обсягом діаграми»: «S1–S6» → «S1–S8» і `cancelBooking(reason)`.
- `adr/0002-repository-layer.md`: `getWorkspace()` додано до переліку методів у «Context and Problem Statement» і в «Методи за споживачами».
- Сама Mermaid-діаграма не змінювалась; рендер перевірено, помилок немає.
- `spec.md` і `DEFENSE.md` не змінено.
