-- every room with its number of confirmed bookings and the total booked value, showing 0 for rooms with none
SELECT rooms.id, rooms.room_number, COUNT(bookings.id) total_confirmed_bookings, COALESCE(SUM(totalprice), 0) total_booked_value
FROM rooms
LEFT JOIN bookings
    ON bookings.room_id = rooms.id AND (bookings.status = 'confirmed' or bookings.status = 'Confirmed')
GROUP BY rooms.id;

-- guests with more than one booking, using GROUP BY and HAVING
SELECT guest_id
FROM bookings
GROUP BY guest_id HAVING COUNT(*) > 1;

-- rooms free for every night from 2026-03-12 to the morning of 2026-03-14, given that a guest checking out frees the room that day
SELECT rooms.id, rooms.room_number
FROM rooms
WHERE NOT EXISTS (
    SELECT 1
    FROM bookings
    WHERE bookings.room_id = rooms.id
      AND (bookings.status = 'confirmed' or bookings.status = 'Confirmed')
      AND bookings.checkout > DATE '2026-03-12'
      AND bookings.checkin < DATE '2026-03-14'  
)

-- nights booked per room in March 2026
SELECT room_id, SUM(checkout - checkin) nights_booked_in_march2026
FROM bookings
WHERE (status = 'confirmed' or status = 'Confirmed')
  AND checkin >= DATE '2026-03-01'
  AND checkin < DATE '2026-04-01'
GROUP BY room_id;