# Product understanding

## Who uses it?

| User | Main goal |
| --- | --- |
| Guest comparing rooms | Find an available room that meets their budget and accessibility needs. |
| Guest ready to book | Know the full price and secure the right room and dates. |
| Guest with an upcoming stay | Reach the owner about a late arrival or special request. |
| Property owner | Set rates, track reservations and follow up on guest messages. |

## Core flows

| Flow | What happens |
| --- | --- |
| Browse rooms | Compare room types, features and nightly rates. Select **Book now** to see room details. |
| Book a stay | Enter dates, check availability, choose a room and review the total. Select **Reserve Now**, enter guest details and submit. The confirmation should match the owner’s calendar. |
| Contact the owner | Send contact details, a subject and a message. The guest sees an acknowledgement and the owner receives the enquiry. |
| Manage rooms | Sign in to **Rooms** to add, edit or remove a listing. Check the saved details in a fresh guest search. |
| Manage bookings | Open a room to add or update a reservation. Check occupied nights in the **Report** calendar and availability in guest search. |
| Manage messages | Open an unread enquiry, follow up using the sender’s contact details and remove the message when handled. |

## Top five risks, highest impact first

1. **Double booking.** Two guests could arrive for one room. The sample database shows room ID 1 booked twice for two nights. 
2. **Wrong price.** Reversing the dates produced a −£2,860 quote on the website. The guest and owner could disagree over what is owed. 
3. **Unreliable confirmation.** A guest may arrive for a booking the owner never received, or retry after a timeout and book twice.
4. **Incorrect room details.** An inaccurate accessibility listing could leave a guest with a room they cannot use.
5. **Lost enquiry.** The owner could miss a late-arrival request and close reception while the guest assumes it was received.

## Assumptions and questions for the product owner

| Working assumption | Question to confirm it |
| --- | --- |
| Checkout morning frees the room for the next guest. | Can another guest check in that day, or do any rooms need a turnaround day? |
| A confirmed stay blocks the room for every booked night. | Does starting a reservation also hold the room? If so, for how long? |
| The guest can rely on the total shown when booking. | When is the price locked, and which fees or taxes must that total include? |
| Saving a room makes its details available to guests. | Should the owner review a draft before publishing it? |
| The owner follows up using the contact details in the enquiry. | Who handles unanswered messages, and how soon should a guest expect a reply? |
