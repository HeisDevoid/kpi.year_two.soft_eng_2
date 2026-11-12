# Use Case діаграма DeskBook

Актори: **Member**, **Manager** (узагальнення: Manager є Member), **Payment Gateway** (зовнішня система — актор, бо сама ініціює взаємодію: надсилає результат оплати).
Система не є актором.

```mermaid
flowchart LR
    Member([Member])
    Manager([Manager])
    PG([Payment Gateway])

    Manager -- "є Member (узагальнення)" --> Member

    subgraph DeskBook["Система DeskBook"]
        UC1([Знайти вільне місце])
        UC2([Забронювати місце])
        UC3([Оплатити бронювання])
        UC4([Скасувати бронювання])
        UC5([Переглянути відгуки])
        UC6([Залишити відгук])
        UC7([Керувати місцями])
        UC8([Переглянути завантаженість])
    end

    Member --- UC1
    Member --- UC2
    Member --- UC4
    Member --- UC6
    Manager --- UC7
    Manager --- UC8
    PG --- UC3

    UC2 -. "«include»" .-> UC1
    UC2 -. "«include»" .-> UC3
    UC5 -. "«extend»" .-> UC1
```

## Обраний UC для заглиблення: UC2 «Забронювати місце»
Ціль актора Member: отримати підтверджене бронювання вільного місця на потрібний інтервал.
Звіряння з ER: Member = User(role=MEMBER|MANAGER); місце = Workspace; результат = Booking(+Payment).
