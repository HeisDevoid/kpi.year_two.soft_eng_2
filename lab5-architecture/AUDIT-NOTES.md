# Нотатки аудиту — Завдання 5 (допомога для DEFENSE)

Перевірки, які виконано:
- Усі учасники Sequence (WebUI, BookingService, AvailabilityService, PaymentService, NotificationService, Scheduler, Database, PaymentGateway) є компонентами ✔
- Межа системи позначена; PaymentGateway/EmailProvider — зовнішні ✔
- Provided/required інтерфейси визначені для кожної залежності між сервісами ✔

Реальні розбіжності, які я бачу (кандидати для ТВОГО аудиту):
1. EmailProvider немає в Лаб. 2–4 як учасник (там лише NotificationService) → додай у spec як зовнішню інтеграцію.
2. Автентифікація (Member «авторизований» у Gherkin S1) не має компонента → або явно поза обсягом, або додай (OAuth/Identity).
3. Scheduler використовує IBooking, але в Лаб. 3 викликає `expireHolds` напряму у BookingService — перевір, що це той самий інтерфейс.
4. Mermaid не має нативних component-діаграм: лейаут flowchart може бути щільним — якщо нечитабельно, переходь на PlantUML/draw.io (вимога курсу до читабельності).
Виправляй через spec.md, не вручну в діаграмі.
