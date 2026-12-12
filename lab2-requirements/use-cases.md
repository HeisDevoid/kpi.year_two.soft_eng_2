# Use Case діаграма DeskBook

```plantuml
@startuml
left to right direction

actor Visitor
actor Admin
actor "Payment Gateway" as PG

Admin -|> Visitor

rectangle "DeskBook" {
  usecase "UC1. Переглянути коворкінги та вільні місця" as UC1
  usecase "UC2. Забронювати місце" as UC2
  usecase "UC3. Оплатити бронювання" as UC3
  usecase "UC4. Фільтрувати місця за зручностями" as UC4
  usecase "UC5. Скасувати своє бронювання" as UC5
  usecase "UC6. Залишити відгук про коворкінг" as UC6
  usecase "UC7. Керувати коворкінгами та місцями" as UC7
  usecase "UC8. Переглянути відгуки" as UC8
}

Visitor -- UC1
Visitor -- UC2
Visitor -- UC3
Visitor -- UC5
Visitor -- UC6
Admin -- UC7
Admin -- UC8
UC3 -- PG

UC2 ..> UC3 : <<include>>
UC4 ..> UC1 : <<extend>>
@enduml
```

Рендер (згенеровано з PlantUML-опису вище на сервері plantuml.com, бо GitHub не відображає PlantUML-блоки):

![UC-діаграма DeskBook](use-cases.png)

- `Admin → Visitor`: узагальнення (адмін наслідує все, що вміє відвідувач).
- `UC2 → UC3` «include»: бронювання завжди включає оплату.
- `UC4 → UC1` «extend»: фільтр необов'язково розширює перегляд.
- UC4 доступний Visitor через UC1.

Обраний для деталізації прецедент: **UC2. Забронювати місце** (разом із включеним UC3).
