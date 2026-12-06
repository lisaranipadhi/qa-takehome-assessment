# API testing

| Robot test | Requests | Coverage |
| --- | ---: | --- |
| Create Read Replace Amend And Delete A Booking | 8 | A successful booking from creation through deletion, including a final read of the deleted booking. |
| Login With Missing Or Incorrect Credentials | 4 | Login with an empty JSON object, valid credentials, a valid cookie at the login endpoint, and a wrong password. |
| Change A One Night Booking With Basic Authentication | 8 | A one-night stay with additionalneeds omitted. The test tries the same price change with no credentials, an invalid cookie and valid HTTP Basic credentials. |

### The eight-request booking flow

The test saves `${token}` from login and `${booking_id}` from creation. All six requests after creation use that same booking ID. PUT, PATCH and DELETE also send `Cookie: token=${token}`.

The recorded run on `restful-booker.herokuapp.com` created booking **5195**. The table shows selected response fields for the JSON bookings and the full response text for deletion and the final read.

| Request | HTTP status | Response body or selected fields | Content-Type | Time |
| --- | ---: | --- | --- | ---: |
| `POST /auth` with username and password | 200 | `{"token":"[redacted]"}` | `application/json` | 682 ms |
| `POST /booking` with price 240 and an unpaid deposit | 200 | `bookingid: 5195`, `totalprice: 240`, `depositpaid: false` | `application/json` | 220 ms |
| `GET /booking/5195` | 200 | `lastname: "Fixturecebd2382bfe0"`, `totalprice: 240`, `depositpaid: false` | `application/json` | 218 ms |
| `PUT /booking/5195` with the full updated booking | 200 | `totalprice: 315`, `depositpaid: false`, `additionalneeds: "Late arrival"` | `application/json` | 220 ms |
| `PATCH /booking/5195` with `{"depositpaid":true}` | 200 | `totalprice: 315`, `depositpaid: true`, `additionalneeds: "Late arrival"` | `application/json` | 220 ms |
| `GET /booking/5195` before deletion | 200 | `lastname: "Fixturecebd2382bfe0"`, `totalprice: 315`, `depositpaid: true` | `application/json` | 219 ms |
| `DELETE /booking/5195` | 201 | `Created` | `text/plain` | 245 ms |
| `GET /booking/5195` after deletion | 404 | `Not Found` | `text/plain` | 297 ms |

All eight Content-Type headers also included `charset=utf-8`. The suite checks the expected status, body and media type and requires response headers to arrive in under 10 seconds.

### How authentication works

| Question | How we checked it |
| --- | --- |
| Which requests are public? | Both booking tests create a booking and read it back without credentials. Both requests expect 200. |
| How do we get and use a token? | Send `BOOKER_USER` and `BOOKER_PASSWORD` as JSON fields `username` and `password` to `POST /auth`. The lifecycle test uses the returned token as a cookie on all three protected writes. |
| What happens when login details are missing or wrong? | Send `{}`, then separately try the correct username with a wrong password. Both responses have status 200 and exactly `{"reason":"Bad credentials"}`. Checking the body tells us that no token was issued. |
| What if the token is sent to the wrong endpoint? | Get a valid token, then send it as a cookie to `POST /auth` with `{}`. The same 200 login error comes back. A cookie accepted for editing a booking cannot be used on its own to obtain another token. |
| Can we change the price without valid credentials? | PATCH the test booking from 240 to 195, first without credentials and then with an invalid cookie. Both responses are 403 `Forbidden`. A public GET confirms the price is still 240. |
| Does HTTP Basic work? | Send the same PATCH with the username and password using HTTP Basic. It returns 200 and a later GET confirms the saved price is 195. The Basic session also deletes this test booking and receives 201. |

The live permission check created booking **3012** without credentials. The create response was 200 with `bookingid: 3012` and `totalprice: 240`. We then sent the same price change three ways.

| Recorded request | Credential sent | Status | Response |
| --- | --- | ---: | --- |
| `POST /auth` with an incorrect account and password | JSON login fields | 200 | `{"reason":"Bad credentials"}` |
| `POST /auth` with `{}` | Valid `Cookie: token=[redacted]` | 200 | `{"reason":"Bad credentials"}` |
| `PATCH /booking/3012` with `{"totalprice":195}` | None | 403 | `Forbidden` |
| `PATCH /booking/3012` with `{"totalprice":195}` | Invalid token cookie | 403 | `Forbidden` |
| `PATCH /booking/3012` with `{"totalprice":195}` | `Authorization: Basic [redacted]` | 200 | Booking JSON with `totalprice: 195` |

The current Robot suite also checks an empty login body without a cookie and a wrong password for the correct username. Those two cases passed against a local test server.

### Where the API differs from its documentation

#### The API accepted a missing field and dropped part of the price

The published `CreateBooking` documentation marks `additionalneeds` as a required string and describes `totalprice` as a number. We sent this complete JSON body to `POST /booking`, leaving out `additionalneeds` and setting the price to 99.75.

```json
{
  "firstname": "TestGuest",
  "lastname": "Fixturec29d1afa78b1",
  "totalprice": 99.75,
  "depositpaid": false,
  "bookingdates": {"checkin": "2027-04-10", "checkout": "2027-04-12"}
}
```

The create response returned **200** with `bookingid: 3045` and `booking.totalprice: 99`. We then sent `GET /booking/3045`. It returned **200** with the full booking shown below.

```json
{
  "firstname": "TestGuest",
  "lastname": "Fixturec29d1afa78b1",
  "totalprice": 99,
  "depositpaid": false,
  "bookingdates": {"checkin": "2027-04-10", "checkout": "2027-04-12"}
}
```

The saved booking has no `additionalneeds` field, and its price is 0.75 lower than the amount submitted.

#### The checkout filter returned the opposite matches

The documentation describes `checkout` as an inclusive lower limit. Booking 3045 checked out on **12 April 2027**, as the GET above shows. We searched on either side of that date and checked for that exact ID in each response.

| Request | Expected under the documented rule | Recorded response |
| --- | --- | --- |
| `GET /booking?checkout=2027-04-11` | Include 3045 because 12 April is after 11 April. | 200. Of 2,090 IDs returned, none was 3045. |
| `GET /booking?checkout=2027-04-13` | Exclude 3045 because 12 April is before 13 April. | 200. The 2,097 IDs returned included 3045. |

#### Requesting a URL-encoded booking returned an error message with status 200

The `GetBooking` documentation shows a URL-encoded response with fields such as `firstname`, `lastname` and `totalprice`. We requested that format for the same booking that had just returned valid JSON.

```http
GET /booking/3045
Accept: application/x-www-form-urlencoded
```

The response returned **200** with the following Content-Type header and one-line body.

```text
Content-Type: text/html; charset=utf-8

formurlencoded is not a function
```

### Website availability search and Postman replay

| Capture | Request | Status | Room IDs in response |
| --- | --- | ---: | --- |
| Chrome search, 13:49 UTC | `GET /ui-api/room?checkin=2026-12-04&checkout=2026-12-05` | 200 | `[3]`. The booking link on screen pointed to ID 3. The immediate direct replay also returned `[3]`. |
| Direct request after clearing the checkout field, 13:55 UTC | `GET /ui-api/room?checkin=2026-12-04` | 200 | `[1, 2, 3]`. The form itself had restored checkout and sent both dates. |
| Same two-date request in Postman, run with Newman | `GET /ui-api/room?checkin=2026-12-04&checkout=2026-12-05` | 200 | `[1, 2]` in 416 ms. |
| Remove only checkout in the same Postman run | `GET /ui-api/room?checkin=2026-12-04` | 200 | `[1, 2, 3]` in 303 ms. |

The Chrome response contained `{"roomid":3,"roomName":"103","type":"Suite","roomPrice":225}` (selected fields). The checkout field showed `05/12/2026` before clearing, we entered an empty value, and it showed `05/12/2026` again afterwards.

**The website API accepted a check-in without a checkout.** We could not submit that search through the guest form. The returned IDs also show why we compared the page with its own captured response when checking what the guest saw.
