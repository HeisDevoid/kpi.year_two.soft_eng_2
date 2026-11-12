# Нотатки аудиту — Завдання 3 (допомога для DEFENSE)

Перевірки, які виконано:
- Кожен сценарій S1–S5 має діаграму; у кожній є alt/opt/loop/par ✔
- Activation bars: BS у S1/S2/S5 активується до alt і деактивується після; PS у S1/S3 — так само ✔
- Кроки S1–S5 збігаються з Gherkin (PENDING+hold 10 хв, CONFIRMED+email, SLOT_TAKEN+до 3 інтервалів, CANCELLED, EXPIRED, OUT_OF_HOURS) ✔
- Учасники ↔ ER: Database зберігає Booking/Payment/Workspace/Coworking; PaymentService працює з Payment; AvailabilityService — з Workspace/Booking ✔

Реальні розбіжності/ризики, які я бачу (кандидати для ТВОГО аудиту):
1. Gherkin S3 не описує випадок «відхилення прийшло, коли Booking уже EXPIRED» — а діаграма S3 його містить (alt-гілка). Виправ через spec/Gherkin, а не лише діаграму.
2. S5: часові межі беруться з «getWorkingHours(workspaceId)», а в ER робочі години — атрибути Coworking → правильно звертатись до Coworking через Workspace. Узгодь назву виклику.
3. Scheduler (S4) відсутній в ER та Лаб. 2; це технічний учасник — вирішуй: додати в spec як компонент (рекомендовано, див. Лаб. 5).
Виправляй через spec.md.
