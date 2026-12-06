# Exploratory testing

## Session 1 — The admin area

**Charter.** Explore the admin area from the owner’s point of view. What can the owner do, and where might they run into difficulty?

### What we explored

- **Rooms.** We could see the existing rooms and add a new one. The form let us enter a room number, choose a room type, set the nightly price and select features such as WiFi. We added an accessible Twin at £143 per night and found it in the guest search.
- **Report.** This page had a booking calendar. We could use it to see bookings by date and return to **Rooms** to look up a room’s details.
- **Messages.** The inbox showed the sender and subject of each enquiry. We could open a message to read the full question and see the guest’s email address and phone number.

### Questions

What details should the owner have to fill in before guests can book a room? Should every new room appear on the home page? How can the owner tell which enquiries still need a reply?

### Any bugs we noticed

The new Twin appeared in the guest search with **“Please enter a description for this room”** on its card. Guests could see the owner’s editing prompt where the room description should be.

### What we covered

We created a room, checked its guest listing, opened the booking calendar and read a test enquiry. We skipped changes to the property’s branding and other guests’ reservations.

### Heuristic used

**Role-based tour.** We used the site as an owner managing rooms, bookings and messages, then switched to the guest view to see how the room we added was listed.

## Session 2 — API endpoints behind browser actions

**Charter.** Explore the website with Chrome DevTools open. Which API calls does the browser make, and how do the responses relate to what users see?

### What we explored

**Calls we saw in Chrome DevTools.** We traced these actions on the guest site and in the admin area. The admin navigation and logout checks were a follow-up on 5 December.

| Browser action | Request seen in DevTools | What we observed |
| --- | --- | --- |
| Open the home page | `GET /ui-api/branding` | Returned the property details. |
| Load the room cards | `GET /ui-api/room` | Returned a list of room details. |
| Click **Book now** for room 101 | `GET /ui-api/room/1` | Returned room 101, a Single at £100. The browser opened the reservation page for ID 1 and displayed **Reserve Now**. |
| Open that reservation page | `GET /ui-api/report/room/1` | A separate room-report request returned HTTP 200. Individual calendar dates were outside this check. |
| Click **Check Availability** for 5–6 December | `GET /ui-api/room?checkin=2026-12-05&checkout=2026-12-06` | Returned IDs 1, 2 and 3. The guest saw three links with those IDs and the selected dates. |
| Reopen the admin inbox after removing the test enquiry | `GET /ui-api/message` | The inbox response returned HTTP 200 and contained zero messages with the test subject. |
| Sign in as the owner | `POST /ui-api/auth/login` | Returned HTTP 200. The browser opened the admin Rooms page. |
| Refresh the admin Rooms page | `POST /ui-api/auth/validate` | Returned HTTP 200 and the room editor stayed visible. We also saw this call when moving to other admin pages. |
| Load the admin navigation bar | `GET /ui-api/message/count` | The browser requested the unread-message count separately from the inbox list. It returned HTTP 200. |
| Open room ID 3 from the admin room list | `GET /ui-api/booking?roomid=3` | The room page requested its bookings and received HTTP 200. The same page also fetched the room details with `GET /ui-api/room/3`. |
| Open **Report** | `GET /ui-api/report` | Returned HTTP 200 when the property-wide calendar opened. The guest reservation page used the room-specific report shown above. |
| Click **Logout** | `POST /ui-api/auth/logout` | Returned HTTP 500. The browser still took us to the public home page. |

**Other calls used by the website forms.** These rows describe what each button sends. The follow-up did not collect live responses for them. Each ID in braces stands for the record selected on screen.

| Browser action | Request in the frontend | What the form sends or requests |
| --- | --- | --- |
| Submit a guest reservation or add a booking from the owner calendar | `POST /ui-api/booking` | Creates a booking for the selected room, guest and dates. Both forms use the same endpoint. |
| Save changes to a booking in the room editor | `PUT /ui-api/booking/{bookingId}` | Sends the edited booking details, then refreshes that room’s booking list on success. |
| Remove a booking from the room editor | `DELETE /ui-api/booking/{bookingId}` | Requests removal of the selected booking. |
| Click **Create** on the admin Rooms page | `POST /ui-api/room` | Submits the new room’s number, type, price, accessibility and features. |
| Save an existing room | `PUT /ui-api/room/{roomId}` | Sends the updated details for that room. |
| Click the remove icon beside a room | `DELETE /ui-api/room/{roomId}` | Requests removal of that room, then reloads the inventory on success. |
| Submit the public contact form | `POST /ui-api/message` | Sends the guest’s name, email, phone, subject and message. |
| Open an enquiry in the owner inbox | `GET /ui-api/message/{messageId}` | Loads the full message and the sender’s contact details. |
| Open an unread enquiry | `PUT /ui-api/message/{messageId}/read` | Marks it as read after the details load. Opening an already-read enquiry skips this update. |
| Click the remove icon beside an enquiry | `DELETE /ui-api/message/{messageId}` | Requests removal of that enquiry, then refreshes the inbox and unread count on success. |
| Save the **Branding** form | `PUT /ui-api/branding` | Sends the edited property details. Opening the form uses `GET /ui-api/branding` to load the current values. |

### Questions

Should the availability endpoint accept a check-in without a checkout? Where should an invalid date range be rejected? What should the owner see if the logout request fails?

### Any bugs we noticed

A checkout before check-in still produced a successful availability response. Following a returned room link showed **−29 nights and a total of −£2,860**. The same room for two valid nights cost £240 including fees. We also found that clearing checkout in the browser restored its old value, while a direct GET with only check-in returned rooms. Whether that one-date search is intentional needs confirmation.

During the logout check, the move to the home page looked like a successful sign-out even though the request returned HTTP 500. The server-side session outcome remains unverified.

### What we covered

We traced guest browsing and availability, admin sign-in and logout, room bookings, calendars and the inbox. We also reviewed the frontend calls for creating, editing and deleting records. We skipped live booking submission, payment and changes to shared records during the follow-up.

### Heuristic used

**Follow the data.** We picked one field to track, the room ID, and followed it from the search response to the booking link. Counting cards alone could miss a link that opens the wrong room.

## Session 3 — Contacting the owner

**Charter.** Explore how a guest can contact the owner. What is that experience like from the guest’s first question through to the owner receiving it?

### What we explored

- We entered a name and subject, waited 15 minutes and submitted with the other fields blank. The form kept both values and explained which fields needed attention. When the test could not find a navigation link, we recreated the draft in a fresh browser. Moving between **Rooms** and **Contact** preserved that draft. Refreshing cleared it.
- We entered 2,001 message characters, then removed one. At 2,000 the length error disappeared while errors for other blank fields remained.
- We sent a valid enquiry about bicycle storage. The acknowledgement included the subject. The owner received an unread message with the same subject, full question, email and phone number.

### Questions

Should an accidental refresh erase a draft? How would a guest and the owner identify the right enquiry if two messages had the same subject?

### Any bugs we noticed

The valid enquiry reached the inbox intact. One usability concern was that a refresh erased the draft. Whether the form should restore it is a product decision.

### What we covered

Required fields, the upper message-length limit, navigation, refresh and guest-to-inbox delivery. We skipped outbound email, an actual reply and two staff members handling the same message.

### Heuristic used

**Boundary testing and a data tour.** We tried the exact message-length limit and one character beyond it, then followed a single enquiry from the guest form to the owner’s inbox.
