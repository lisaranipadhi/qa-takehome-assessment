# Data audit

### Reversed and 0 day stays

Problem:

- Booking 3 has −2 nights.
- Booking 4 has zero nights.

Fix:

- Require checkout after check-in.

```sql
-- Add → CHECK (checkout > checkin)
CREATE TABLE bookings (
    id int PRIMARY KEY,
    room_id int,
    guest_id int,
    checkin date,
    checkout date,
    totalprice int,
    depositpaid boolean,
    status text,
    created_at timestamp,
    CHECK (checkout > checkin)
);
```

### References to missing records

Problem:

- Booking 6 references missing room 9. Booking 7 references missing guest 42.
- Message 3 references missing guest 99. Payment 7 references missing booking 15.
- A parent deletion or an out-of-order import may have left these broken links.

Fix:

- Add foreign keys to reject references to missing records.

```sql
-- room_id INT → room_id int REFERENCES rooms(id)
-- guest_id INT → guest_id int REFERENCES guests(id)
CREATE TABLE bookings (
    id int PRIMARY KEY,
    room_id int REFERENCES rooms(id),
    guest_id int REFERENCES guests(id),
    checkin date,
    checkout date,
    totalprice int,
    depositpaid boolean,
    status text,
    created_at timestamp
);

-- guest_id INT → guest_id int REFERENCES guests(id)
CREATE TABLE messages (
    id int PRIMARY KEY,
    guest_id int REFERENCES guests(id),
    subject text,
    created_at timestamp,
    is_read boolean
);

-- booking_id INT → booking_id int REFERENCES bookings(id)
CREATE TABLE payments (
    id int PRIMARY KEY,
    booking_id int REFERENCES bookings(id),
    amount int,
    kind text,
    status text,
    paid_at timestamp
);
```

### Duplicate room number

Problem:

- Rooms 1 and 6 both use number 101. Room entry or migration may have allowed reuse.

Fix:

- Require a unique room number for this property.

```sql
-- room_number TEXT → room_number text UNIQUE
CREATE TABLE rooms (
    id int PRIMARY KEY,
    room_number text UNIQUE,
    room_type text,
    beds int,
    price_per_night int,
    accessible boolean
);
```

### Missing or zero nightly rate

Problem:

- Room 202 has no rate, and room 203 has a zero rate. An unfinished listing or zero default may have been published.

Fix:

- If all rooms are paid, require a rate greater than zero.

```sql
-- price_per_night INT → price_per_night int NOT NULL CHECK (price_per_night > 0)
CREATE TABLE rooms (
    id int PRIMARY KEY,
    room_number text,
    room_type text,
    beds int,
    price_per_night int NOT NULL CHECK (price_per_night > 0),
    accessible boolean
);
```

### Possible duplicate guest profile

Problem:

- Guests 1 and 4 share a normalized email and phone number. A case-sensitive lookup may have created a second profile.

Fix:

- If each email identifies one account, lowercase it before saving and enforce uniqueness on the stored value.

```sql
-- email TEXT → email text UNIQUE CHECK (email = lower(email))
CREATE TABLE guests (
    id int PRIMARY KEY,
    firstname text,
    lastname text,
    email text UNIQUE CHECK (email = lower(email)),
    phone text,
    created_at date
);
```

### Missing phone and malformed email

Problem:

- Guest 3 has no phone number. Guest 5’s email lacks the @ sign. The contact form may have skipped validation.

Fix:

- Check the basic email shape with `LIKE`. If a phone number is required, disallow missing values.

```sql
-- email TEXT → email text CHECK (email LIKE '%@%.%')
-- phone TEXT → phone text NOT NULL
CREATE TABLE guests (
    id int PRIMARY KEY,
    firstname text,
    lastname text,
    email text CHECK (email LIKE '%@%.%'),
    phone text NOT NULL,
    created_at date
);
```

### Inconsistent booking status

Problem:

- Booking 8 stores `Confirmed`, which an exact filter for `confirmed` can miss. A client may have saved it without normalizing it.

Fix:

- Reject uppercase letters in stored statuses.

```sql
-- status TEXT → status text CHECK (status = lower(status))
CREATE TABLE bookings (
    id int PRIMARY KEY,
    room_id int,
    guest_id int,
    checkin date,
    checkout date,
    totalprice int,
    depositpaid boolean,
    status text CHECK (status = lower(status)),
    created_at timestamp
);
```

### Booking entered after checkout

Problem:

- Booking 5 was entered on February 20, after its February 13 checkout. An import may have replaced the original creation timestamp.

Fix:

- Reject created_at after checkout.

```sql
-- Add → CHECK (created_at <= checkout)
CREATE TABLE bookings (
    id int PRIMARY KEY,
    room_id int,
    guest_id int,
    checkin date,
    checkout date,
    totalprice int,
    depositpaid boolean,
    status text,
    created_at timestamp,
    CHECK (created_at <= checkout)
);
```

### Possible duplicate payment capture

Problem:

- Payments 2 and 3 each record a captured charge of 7,500 for booking 2 at 11:31 on February 3. A retry or callback may have been processed twice.

Fix:

- Store the provider transaction ID for each capture and enforce uniqueness so a retried callback cannot record it twice.

```sql
-- Add → provider_transaction_id text UNIQUE
CREATE TABLE payments (
    id int PRIMARY KEY,
    booking_id int,
    amount int,
    kind text,
    status text,
    paid_at timestamp,
    provider_transaction_id text UNIQUE
);
```

### Double-booked room

Problem:

- Confirmed bookings 1 and 2 both reserve room ID 1 for March 12 and 13, 2026.
- Both requests may have passed the availability check before either confirmation was saved.

Fix:

- Check existing booking dates for the rooms before adding new bookings. 


### Booking total differs from listed rate

Problem:

- Booking 8 totals 21,000. Three nights at the listed rate of 6,500 total 19,500.
- A rate change or unrecorded surcharge may explain the difference.

Fix:

- Save the agreed rate and signed adjustments at booking time, then validate the total against them.

### Payments exceed booking totals

Problem:

- Booking 2 collected 15,000 against 7,500 due. Booking 8 collected 25,000 against 21,000 due.
- A duplicate capture or incorrect charge amount may explain the excess.

Fix:

- If overpayments are prohibited, lock the booking and verify the balance in the same transaction that records the charge.

### Deposits marked paid without a captured charge

Problem:

- Bookings 7 and 11 are marked paid. Booking 7 has no charge, and booking 11 has only a failed charge.
- The flag may have been set before capture, or a cash deposit may have gone unrecorded.

Fix:

- Set the paid flag only when a positive deposit payment has been captured.


### Cancelled booking still has a payment balance

Problem:

- Cancelled booking 9 retains 7,600. The workflow may have skipped a refund, or the rate may have been non-refundable.

Fix:

- Initiate a refund on cancellation when the booking terms require it.

### Payment recorded before booking creation

Problem:

- Payment 9 was recorded at 08:40 on February 15, five minutes before booking 6 was created.
- Clock differences, a delayed write, or an imported preauthorization could explain the order.

Fix:

- If pre-booking payments are prohibited, reject payments dated before booking creation.

### Stay began before guest registration

Problem:

- Booking 5 began on February 10, one day before guest 6 registered. A walk-in or late import may explain the dates.

Fix:

- If the property requires registration by check-in, reject earlier stays.

# From data to API

### Reversed dates (fixture booking 3)

**Expected behavior**

Reject a checkout date before check-in.

**Observed behavior**

The API accepted the POST and a GET returned the stored dates unchanged.

**Request**

```http
POST https://restful-booker.herokuapp.com/booking
Accept: */*
Content-Type: application/json

{
  "firstname": "TestGuest",
  "lastname": "Fixture73fcb088e019",
  "totalprice": 240,
  "depositpaid": false,
  "bookingdates": {
    "checkin": "2027-04-12",
    "checkout": "2027-04-10"
  },
  "additionalneeds": "Quiet room"
}
```

**Response**

```http
HTTP 200 OK
Content-Type: application/json; charset=utf-8

{
  "bookingid": 2887,
  "booking": {
    "firstname": "TestGuest",
    "lastname": "Fixture73fcb088e019",
    "totalprice": 240,
    "depositpaid": false,
    "bookingdates": {
      "checkin": "2027-04-12",
      "checkout": "2027-04-10"
    },
    "additionalneeds": "Quiet room"
  }
}
```

**Request**

```http
GET https://restful-booker.herokuapp.com/booking/2887
Accept: */*
```

**Response**

```http
HTTP 200 OK
Content-Type: application/json; charset=utf-8

{
  "firstname": "TestGuest",
  "lastname": "Fixture73fcb088e019",
  "totalprice": 240,
  "depositpaid": false,
  "bookingdates": {
    "checkin": "2027-04-12",
    "checkout": "2027-04-10"
  },
  "additionalneeds": "Quiet room"
}
```

### Zero-night stay (fixture booking 4)

**Expected behavior**

Reject equal dates for an overnight stay.

**Observed behavior**

The API accepted the POST and a GET returned the stored dates unchanged.

**Request**

```http
POST https://restful-booker.herokuapp.com/booking
Accept: */*
Content-Type: application/json

{
  "firstname": "TestGuest",
  "lastname": "Fixture8a1991c79e57",
  "totalprice": 240,
  "depositpaid": false,
  "bookingdates": {
    "checkin": "2027-04-12",
    "checkout": "2027-04-12"
  },
  "additionalneeds": "Quiet room"
}
```

**Response**

```http
HTTP 200 OK
Content-Type: application/json; charset=utf-8

{
  "bookingid": 2905,
  "booking": {
    "firstname": "TestGuest",
    "lastname": "Fixture8a1991c79e57",
    "totalprice": 240,
    "depositpaid": false,
    "bookingdates": {
      "checkin": "2027-04-12",
      "checkout": "2027-04-12"
    },
    "additionalneeds": "Quiet room"
  }
}
```

**Request**

```http
GET https://restful-booker.herokuapp.com/booking/2905
Accept: */*
```

**Response**

```http
HTTP 200 OK
Content-Type: application/json; charset=utf-8

{
  "firstname": "TestGuest",
  "lastname": "Fixture8a1991c79e57",
  "totalprice": 240,
  "depositpaid": false,
  "bookingdates": {
    "checkin": "2027-04-12",
    "checkout": "2027-04-12"
  },
  "additionalneeds": "Quiet room"
}
```

## Bug report

### Two confirmed bookings assigned to room 101 on the same nights

Problem:

- **High severity.** Confirmed bookings 1 and 2 both cover March 12 and 13, 2026, in room 101. Staff may have to move a guest or cancel a reservation.
- Load [create_data.sql](create_data.sql) and compare booking 1 (March 10–14) with booking 2 (March 12–15). Both use room ID 1.
- Both requests may have passed the availability check before either committed.

Fix:

- Resolve the conflicting bookings, apply the [overlap constraint](#double-booked-room), and return a conflict response when it rejects a booking.
