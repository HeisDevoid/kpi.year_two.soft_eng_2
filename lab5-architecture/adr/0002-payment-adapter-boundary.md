# 0002. PaymentService як адаптер до Payment Gateway

* Status: accepted
* Date: 2026-11-13

## Decision Outcome
Уся робота із зовнішнім Gateway (checkout, webhook, підпис) ізольована в PaymentService; BookingService бачить лише IPayment і подію `onPaymentResult`. Це робить Gateway замінним і тримає дані картки поза межею системи (NFR-3).
