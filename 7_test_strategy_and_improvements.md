# Test strategy for the booking website

One guest should be able to book one available room at the quoted price. The owner should see that reservation and receive any enquiry about the stay.

## Test pyramid

```text
        ██         UI end-to-end — a few complete guest and owner journeys
      ██████       API and database — booking rules shared by both views
    ██████████     Unit — many fast checks of individual rules
```

**Unit.** On every change, check one-night stays, equal or reversed dates, checkout-day turnover, fractional prices and fees. These rules are quick to test with a table of inputs.

**API and database.** Use RequestsLibrary to create, amend and cancel a website booking. Read back each change. Try a rejected update and two simultaneous reservations for one room. This checks what was saved. The standalone practice API has its own inventory.

**UI end-to-end.** Use Selenium where two users see the same data. Compare the guest confirmation with the owner’s calendar and the guest’s enquiry with the owner’s inbox entry.

**Manual exploration.** Each release, explore the changed journey with a keyboard and a narrow screen. Try changing dates mid-booking or losing a logout response. Judge whether the user can understand what happened and recover.

## Suites and release checklist

**Smoke suite, each deployment.** Search two nights, open the room, check the quote and book it in test inventory. Match its confirmation to the owner’s calendar. Send one enquiry and find it in the inbox. Log out and reopen an admin page to confirm sign-in is required.

**Regression suite, nightly and before release.** Cover adjacent and overlapping stays, retries after a lost confirmation, rejected edits, published room rates, keyboard date labels and messages at 2,000 and 2,001 characters. Reconcile captured charges with booking totals.

**Release checklist**

- [ ] Run unit, API, smoke and regression tests on the candidate. Explore the changed area.
- [ ] Hold release for double bookings, wrong payable totals or a still-active session after logout. Assign remaining issues an owner.
- [ ] After deployment, repeat smoke checks with designated test inventory. Roll back if a critical journey breaks.

## Shared data and flaky tests

Use future dates, unique test names and the IDs returned by each run. Verify the name before editing or deleting a record. If a reset removes it, record the reset and restart with fresh data.

Wait for the response or visible state. On failure, keep the first screenshot and redacted request and response. Retry reads briefly. After a booking timeout, look up the test guest before resubmitting. Keep the first failure even if a rerun passes.

## Three measures to track first

| Measure | Why it matters |
| --- | --- |
| Missing, duplicate or overlapping reservations per 100 confirmations checked | Shows how often the guest’s promised room is at risk. Count each affected confirmation once. |
| Incorrect quotes per 100 checked against dates, rate and fees | Detects pricing errors before the guest commits. |
| Smoke runs that fail then pass unchanged per 100 runs | Shows how often a release decision is delayed by an unreliable test or environment. |

## Five improvements, in priority order

| Priority | Problem | Change | Effort / value |
| ---: | --- | --- | --- |
| 1 | Two confirmed stays overlap. | Enforce one confirmed stay per room-night in the database. Test simultaneous requests. | High / very high — prevents double bookings. |
| 2 | Reversed dates yielded a negative quote. | Validate dates on the server and explain the error beside the picker. | Medium / very high — protects guest pricing. |
| 3 | Captured charges exceeded the amount due. | Reconcile captures to the balance and deduplicate payment notifications by transaction ID. | Medium / high — prevents excess charges. |
| 4 | Logout returned 500 but looked successful. | Show a retry on failure and verify session invalidation on success. | Medium / high — owners can trust sign-out. |
| 5 | Shared inventory changes during tests. | Isolate booking fixtures. Compare room links with the response from the same search. | Medium / high — makes failures reproducible. |
