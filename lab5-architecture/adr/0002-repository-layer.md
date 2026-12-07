# 0002. Доступ до бази лише через BookingRepository

* Status: accepted
* Date: 2026-12-08

## Considered Options
* A. Кожен сервіс сам пише SQL.
* B. Окремий шар BookingRepository з інтерфейсом IRepository.

## Decision Outcome
Обрано **B** (критерій 6 у `spec.md`): запити зібрані в одному місці, сервіси не залежать від схеми бази.

### Consequences
* Bad: один репозиторій на чотири сутності з часом доведеться розділити.
