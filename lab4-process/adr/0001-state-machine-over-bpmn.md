# 0001. Машина станів замість Activity/BPMN

* Status: accepted
* Date: 2026-11-13

## Considered Options
* A. Activity-діаграма: добре для потоку дій, гірше показує допустимі переходи й таймаути.
* B. BPMN: потрібні пули (Member / DeskBook / Gateway), але ER і Sequence вже показують взаємодії.
* C. State machine Booking: статуси вже є в ER (`Booking.status`), переходи з FR-4…FR-9, таймаут — це подія.

## Decision Outcome
**C**: єдина форма (курс забороняє «дві нотації»), напряму відображається на `Booking.status`, повнота переходів перевіряється таблицею.
Ризик: swimlanes немає → ролі зазначено в таблиці повідомлень.
