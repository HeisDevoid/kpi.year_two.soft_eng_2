# Use Case діаграма DeskBook

```mermaid
flowchart LR
    Visitor([Visitor])
    Admin([Admin])
    PG([Payment Gateway])

    Admin -->|"узагальнення"| Visitor

    subgraph DeskBook["Система DeskBook"]
        UC1([UC1. Переглянути коворкінги та вільні місця])
        UC2([UC2. Забронювати місце])
        UC3([UC3. Оплатити бронювання])
        UC4([UC4. Фільтрувати місця за зручностями])
        UC5([UC5. Скасувати своє бронювання])
        UC6([UC6. Залишити відгук про коворкінг])
        UC7([UC7. Керувати коворкінгами та місцями])
        UC8([UC8. Переглянути відгуки])
    end

    Visitor --- UC1
    Visitor --- UC2
    Visitor --- UC3
    Visitor --- UC5
    Visitor --- UC6
    Admin --- UC7
    Admin --- UC8
    UC3 --- PG

    UC2 -. "«include»" .-> UC3
    UC4 -. "«extend»" .-> UC1
```

- `Admin → Visitor`: узагальнення (адмін наслідує все, що вміє відвідувач).
- `UC2 → UC3` «include»: бронювання завжди включає оплату.
- `UC4 → UC1` «extend»: фільтр необов'язково розширює перегляд.
- UC4 доступний Visitor через UC1.

Обраний для деталізації прецедент: **UC2. Забронювати місце** (разом із включеним UC3).
