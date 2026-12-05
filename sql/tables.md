# Database tables

## rooms

| id | room_number | room_type | beds | price_per_night | accessible |
| --- | --- | --- | --- | --- | --- |
| 1 | 101 | Single | 1 | 2500 | false |
| 2 | 102 | Double | 2 | 4000 | true |
| 3 | 103 | Twin | 2 | 3800 | false |
| 4 | 201 | Family | 4 | 6500 | true |
| 5 | 202 | Suite | 2 | `NULL` | false |
| 6 | 101 | Double | 2 | 4000 | false |
| 7 | 203 | Single | 1 | 0 | false |

## guests

| id | firstname | lastname | email | phone | created_at |
| --- | --- | --- | --- | --- | --- |
| 1 | Rahul | Verma | rahul.verma@example.com | 9800000001 | 2026-01-04 |
| 2 | Meera | Nair | meera.nair@example.com | 9800000002 | 2026-01-09 |
| 3 | Arjun | Mehta | arjun.mehta@example.com | `NULL` | 2026-01-15 |
| 4 | Rahul | Verma | Rahul.Verma@example.com | 9800000001 | 2026-01-20 |
| 5 | Fatima | Khan | fatima.khanexample.com | 9800000005 | 2026-02-01 |
| 6 | Daniel | Joseph | daniel.joseph@example.com | 9800000006 | 2026-02-11 |
| 7 | Priya | Iyer | priya.iyer@example.com | 9800000007 | 2026-02-14 |
| 8 | Sameer | Ali | sameer.ali@example.com | 9800000008 | 2026-02-25 |

## bookings

| id | room_id | guest_id | checkin | checkout | totalprice | depositpaid | status | created_at |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 1 | 1 | 2026-03-10 | 2026-03-14 | 10000 | true | confirmed | 2026-02-01 10:00:00 |
| 10 | 2 | 1 | 2026-04-02 | 2026-04-04 | 8000 | false | confirmed | 2026-02-26 21:10:00 |
| 11 | 6 | 6 | 2026-03-12 | 2026-03-13 | 4000 | true | confirmed | 2026-02-27 10:00:00 |
| 2 | 1 | 2 | 2026-03-12 | 2026-03-15 | 7500 | true | confirmed | 2026-02-03 11:30:00 |
| 3 | 2 | 3 | 2026-03-05 | 2026-03-03 | 8000 | false | confirmed | 2026-02-04 09:15:00 |
| 4 | 3 | 4 | 2026-03-20 | 2026-03-20 | 3800 | false | confirmed | 2026-02-06 16:00:00 |
| 5 | 4 | 6 | 2026-02-10 | 2026-02-13 | 19500 | true | confirmed | 2026-02-20 12:00:00 |
| 6 | 9 | 7 | 2026-03-08 | 2026-03-09 | 2500 | true | confirmed | 2026-02-15 08:45:00 |
| 7 | 2 | 42 | 2026-03-18 | 2026-03-21 | 12000 | true | confirmed | 2026-02-16 14:20:00 |
| 8 | 4 | 2 | 2026-03-25 | 2026-03-28 | 21000 | true | Confirmed | 2026-02-18 19:05:00 |
| 9 | 3 | 8 | 2026-03-12 | 2026-03-14 | 7600 | true | cancelled | 2026-02-22 07:40:00 |

## payments

| id | booking_id | amount | kind | status | paid_at |
| --- | --- | --- | --- | --- | --- |
| 1 | 1 | 10000 | charge | captured | 2026-02-01 10:02:00 |
| 2 | 2 | 7500 | charge | captured | 2026-02-03 11:31:00 |
| 3 | 2 | 7500 | charge | captured | 2026-02-03 11:31:00 |
| 4 | 5 | 19500 | charge | captured | 2026-02-20 12:01:00 |
| 5 | 8 | 25000 | charge | captured | 2026-02-18 19:06:00 |
| 6 | 9 | 7600 | charge | captured | 2026-02-22 07:41:00 |
| 7 | 15 | 4000 | charge | captured | 2026-02-24 13:00:00 |
| 8 | 11 | 4000 | charge | failed | 2026-02-27 10:01:00 |
| 9 | 6 | 2500 | charge | captured | 2026-02-15 08:40:00 |

## messages

| id | guest_id | subject | created_at | is_read |
| --- | --- | --- | --- | --- |
| 1 | 2 | Late check-in | 2026-02-03 12:00:00 | true |
| 2 | 1 | Parking | 2026-02-02 09:00:00 | false |
| 3 | 99 | Refund request | 2026-02-23 18:30:00 | false |
| 4 | 8 | Cancellation | 2026-02-22 07:45:00 | true |
