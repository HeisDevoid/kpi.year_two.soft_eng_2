# language: uk
Функціонал: Забронювати місце (UC2)
  Як Visitor, я хочу забронювати вільне місце на потрібний час і оплатити його,
  щоб місце гарантовано було моїм.

  Передумова:
    Дано Coworking з open_time 08:00 і close_time 22:00
    І Workspace "D-12" у цьому Coworking з hourly_rate 50 грн

  Сценарій: S1. Успішне бронювання
    Дано "D-12" вільне з 10:00 до 13:00
    Коли Visitor бронює "D-12" з 10:00 до 13:00
    То створюється Booking зі статусом pending і total_price 150 грн
    І hold_expires_at на 10 хвилин пізніше за created_at
    І створюється Payment зі статусом pending
    Коли Payment Gateway надсилає succeeded
    То Payment має статус succeeded
    І Booking має статус confirmed

  Структура сценарію: S2. Час уже зайнятий
    Дано існує Booking "D-12" з 11:00 до 12:00 зі статусом <статус>
    Коли Visitor бронює "D-12" з 10:00 до 13:00
    То новий Booking не створюється

    Приклади:
      | статус                                  |
      | confirmed                               |
      | pending, у якого hold_expires_at не минув |

  Сценарій: S3. Картку відхилено, повторна оплата
    Дано Booking зі статусом pending, у якого hold_expires_at не минув
    Коли Payment Gateway надсилає failed
    То Payment має статус failed
    І Booking лишається pending
    Коли Visitor повторює оплату до hold_expires_at
    То створюється новий Payment зі статусом pending

  Сценарій: S4. Не оплачено за 10 хвилин
    Дано Booking зі статусом pending без Payment зі статусом succeeded
    Коли настає hold_expires_at
    То Booking має статус expired
    І слот доступний іншим відвідувачам

  Сценарій: S5. Коворкінг зачинений у вибраний час
    Коли Visitor бронює "D-12" з 21:00 до 23:00
    То Booking не створюється
    І Visitor бачить, що інтервал виходить за робочі години

  Сценарій: S6. Бронювання стик-в-стик
    Дано існує Booking "D-12" з 11:00 до 12:00 зі статусом confirmed
    Коли Visitor бронює "D-12" з 12:00 до 13:00
    То створюється Booking зі статусом pending

  Сценарій: S7. Неактивне місце
    Дано "D-12" має is_active = false
    І "D-12" вільне з 10:00 до 13:00
    Коли Visitor бронює "D-12" з 10:00 до 13:00
    То Booking не створюється
    І Visitor бачить, що місце недоступне для бронювання

  Структура сценарію: S8. Пізній колбек після expired
    Дано Booking зі статусом expired, у якого hold_expires_at уже минув
    Коли Payment Gateway надсилає <результат>
    То Booking лишається expired

    Приклади:
      | результат |
      | succeeded |
      | failed    |
