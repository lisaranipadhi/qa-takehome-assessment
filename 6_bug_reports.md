# Bug reports

Severity describes the impact on the guest, owner or API client. Priority is the proposed order for action. **P0** means address immediately, **P1** means fix in the next release of the affected product, and **P2** means schedule a fix. The database findings describe sample booking and payment records.

## Two guests hold confirmed bookings for the same room on the same nights

**Kind** Data integrity problem. **Environment** PostgreSQL booking dataset, room ID 1, room number 101.

**Steps to reproduce.** Look up confirmed bookings for room ID 1 that cover any night from 12 March through 13 March 2026. Use the room ID because two room records have the display number 101.

```sql
SELECT id, room_id, guest_id, checkin, checkout, status
FROM bookings
WHERE room_id = 1 AND LOWER(status) = 'confirmed'
  AND checkin < DATE '2026-03-14' AND checkout > DATE '2026-03-12'
ORDER BY id;
```

**Actual result and evidence**

| Booking | Room ID | Guest ID | Check-in | Checkout | Status |
| ---: | ---: | ---: | --- | --- | --- |
| 1 | 1 | 1 | 2026-03-10 | 2026-03-14 | confirmed |
| 2 | 1 | 2 | 2026-03-12 | 2026-03-15 | confirmed |

**Expected result and basis.** A confirmed stay occupies the room for each night up to checkout morning. Only one reservation should be confirmed for room ID 1 on each of 12 and 13 March.

**Severity High** — one guest could arrive without a room. **Priority P0** — reconcile the conflicting reservations and check that a second confirmation is rejected before relying on the inventory.

## A reversed stay produces a negative guest quote

**Kind** Functional bug. **Environment** Chrome, guest availability search and reservation page on `automationintesting.online`.

**Steps to reproduce.** Open the home-page date picker. Move check-in into the following month while leaving checkout on its earlier date. Click **Check Availability**, open an offered room and read **Price Summary**. Repeat with checkout two nights after check-in as a control.

**Actual result and evidence.** The reversed range returned rooms. The reservation page showed **−29 nights** and **−£2,860**. The same room for two valid nights showed **£240 including fees**. The observation ended at the quote.

**Expected result and basis.** The site sells rooms by the night. Checkout must follow check-in before a guest can receive a price. Correct the dates in the picker or explain the error before presenting a bookable room.

**Severity High** — the guest is shown a price the property cannot honour as an ordinary room charge. **Priority P0** — the error is visible on the main booking path before the guest commits.

## Captured charges exceed the booking total

**Kind** Data reconciliation problem. **Environment** PostgreSQL booking and payment dataset. Amounts below use the stored units.

**Steps to reproduce.** Sum the captured charges for each booking, then compare that sum with its recorded total.

```sql
SELECT b.id, b.totalprice, SUM(p.amount) AS captured
FROM bookings b
JOIN payments p ON p.booking_id = b.id
WHERE p.kind = 'charge' AND p.status = 'captured'
GROUP BY b.id, b.totalprice
HAVING SUM(p.amount) > b.totalprice
ORDER BY b.id;
```

**Actual result and evidence**

| Booking | Booking total | Captured | Excess |
| ---: | ---: | ---: | ---: |
| 2 | 7,500 | 15,000 | 7,500 |
| 8 | 21,000 | 25,000 | 4,000 |

Payment rows 2 and 3 each record a 7,500 capture against booking 2 at **2026-02-03 11:31**. The matching amounts and timestamps warrant investigation. The cause is unconfirmed.

**Expected result and basis.** A charge must reconcile to the agreed booking amount or an identifiable adjustment. These records contain no adjustment that accounts for either excess.

**Severity High** — the recorded excess could translate into an overcharge or an incorrect balance. **Priority P0** — reconcile both bookings before using these totals for billing.

## Logout returns an error while the owner sees the public home page

**Kind** State-change and feedback bug. **Environment** Chrome DevTools, signed-in owner on `automationintesting.online`, 5 December 2026.

**Steps to reproduce.** Open the Network panel and preserve the log. Sign in, refresh **Rooms**, then click **Logout**. Compare the logout response with the page the browser opens.

**Actual result and evidence.** Sign-in sent `POST /ui-api/auth/login` and received **200**. Refresh sent `POST /ui-api/auth/validate` and received **200**. Logout sent `POST /ui-api/auth/logout` and received **500**, but the browser opened the public home page. The server-side session state after the error was unverified.

**Expected result and basis.** Logout should give the owner a reliable indication that the session has ended. If the server cannot confirm that, the interface should explain the failure and offer a retry.

**Severity Medium** — an owner on a shared device could believe sign-out succeeded. **Priority P1** — resolve the ambiguous outcome and verify session invalidation on the next release.

## An owner’s editing instruction appears on a public room card

**Kind** UX and content bug across the admin and guest views. **Environment** `automationintesting.online`, signed-in owner and a separate guest browser.

**Steps to reproduce.** On **Admin → Rooms**, enter a unique room number. Choose an accessible Twin, select WiFi, set the price to £143 and click **Create**. In the guest browser, click **Check Availability**, find the new Twin and read its description.

**Actual result and evidence.** The new Twin appeared at **£143 per night**. Its guest-facing description was **“Please enter a description for this room”**.

**Expected result and basis.** The guest card helps travellers compare rooms. It should show a description intended for guests or omit the description until the owner supplies one. Instructions to the editor belong in the admin form.

**Severity Low** — guests can still book, but the description gives them no information about the room. **Priority P2** — fix the default text or its publication rule when updating the room editor.

## A booking price of 99.75 is silently saved as 99

**Kind** API data-loss bug. **Environment** Standalone Restful-booker API, `restful-booker.herokuapp.com`, JSON requests.

**Steps to reproduce.** Send `POST /booking` with the following body, using a fresh test surname. Then send `GET /booking/{id}` using the ID returned by the POST.

```json
{"firstname":"TestGuest","lastname":"PriceTest","totalprice":99.75,"depositpaid":false,"bookingdates":{"checkin":"2027-04-10","checkout":"2027-04-12"}}
```

**Actual result and evidence.** The recorded POST returned **200** with `bookingid: 3045` and `booking.totalprice: 99`. `GET /booking/3045` also returned **200** with `totalprice: 99`. The amount read back was 0.75 below the amount submitted.

**Expected result and basis.** The create contract defines `totalprice` as a number. An accepted amount should survive a readback exactly. If only whole numbers are supported, the API should say so and reject a fractional amount.

**Severity High** — a successful request changes a monetary value without telling the caller. **Priority P1** — fix the price rule before clients rely on stored totals.

## The checkout filter excludes a booking on the wrong side of the cutoff

**Kind** API documentation mismatch. **Environment** Standalone Restful-booker booking search, `restful-booker.herokuapp.com`.

**Steps to reproduce.** Create a test booking from 10 to 12 April 2027 and keep its ID. Confirm the checkout with a GET. Search once with an 11 April cutoff and once with a 13 April cutoff. Look for that ID in each result.

**Actual result and evidence.** `GET /booking/3045` returned checkout `2027-04-12`. Both searches returned **200**.

| Search | Expected for ID 3045 | Observed |
| --- | --- | --- |
| `GET /booking?checkout=2027-04-11` | Included | Absent from 2,090 results |
| `GET /booking?checkout=2027-04-13` | Excluded | Present among 2,097 results |

**Expected result and basis.** The published filter defines checkout as an inclusive lower limit. A booking checking out on 12 April qualifies for a cutoff of 11 April and falls outside a cutoff of 13 April.

**Severity Medium** — clients can silently omit bookings they need. **Priority P1** — agree on the filter direction and align the implementation and documentation before clients build workarounds.

## Requesting a documented response format returns an error message with HTTP 200

**Kind** API response-format bug. **Environment** Standalone Restful-booker, `restful-booker.herokuapp.com`, booking detail endpoint.

**Steps to reproduce.** Use a booking you created and read it with `Accept: application/json`. Send the same GET again, changing only the Accept header to `application/x-www-form-urlencoded`.

**Actual result and evidence.** The JSON read of booking 3045 returned **200** with the booking fields. The other format produced this exchange.

```http
GET /booking/3045
Accept: application/x-www-form-urlencoded

HTTP 200
Content-Type: text/html; charset=utf-8

formurlencoded is not a function
```

**Expected result and basis.** The booking detail contract shows a URL-encoded response containing guest and price fields. A client requesting that format should receive a parseable booking.

**Severity Medium** — clients using this format receive no usable booking despite the success status. **Priority P2** — JSON remains usable while the documented format is repaired.

## The website API accepts a search the guest date picker cannot submit

**Kind** UX and website/API behaviour mismatch. **Environment** Chrome guest search on `automationintesting.online` and a Postman replay against that website’s own room endpoint, 4 December 2026.

**Steps to reproduce.** Search with both dates and capture the GET in the Network panel. Clear checkout and search again. Replay the captured request in Postman, then remove only the checkout parameter.

**Actual result and evidence.** Clearing the field restored **05/12/2026**, so the browser still sent both dates. In the same Postman run, these two requests both returned room lists.

| Request | HTTP status | Room IDs |
| --- | ---: | --- |
| `GET /ui-api/room?checkin=2026-12-04&checkout=2026-12-05` | 200 | 1, 2 |
| `GET /ui-api/room?checkin=2026-12-04` | 200 | 1, 2, 3 |

**Expected result and basis.** Guests use search to find rooms free for their stay. If both dates are required, the endpoint should explain a missing checkout. If a one-date search is supported, its meaning should be clear. The intended one-date rule needs an owner decision.

**Severity Low** — the inputs produce different room lists, but no incorrect booking was observed. **Priority P2** — clarify the search rule before changing either interface.
