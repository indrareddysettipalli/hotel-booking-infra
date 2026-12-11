SELECT setseed(0.42);

INSERT INTO hotel_bookings
    (id, org_id, hotel_id, city, checkin_date, checkout_date, amount, status, created_at)
SELECT
    gen_random_uuid(),
    org_id,
    hotel_id,
    city,
    (created_at + lead_days * INTERVAL '1 day')::date                      AS checkin_date,
    (created_at + (lead_days + nights) * INTERVAL '1 day')::date           AS checkout_date,
    round((nights * price_per_night)::numeric, 2)                          AS amount,
    CASE
        WHEN r < 0.50 THEN 'confirmed'
        WHEN r < 0.65 THEN 'pending'
        WHEN r < 0.85 THEN 'cancelled'
        ELSE 'completed'
    END                                                                    AS status,
    created_at
FROM (
    SELECT
        (ARRAY[
            'a1f0c3d2-1111-4a8b-9c01-000000000001',
            'b2e1d4c3-2222-4b9c-8d02-000000000002',
            'c3d2e5b4-3333-4cad-9e03-000000000003',
            'd4c3f6a5-4444-4dbe-8f04-000000000004',
            'e5b4a7f6-5555-4ecf-9a05-000000000005'
        ])[1 + floor(random() * 5)::int]::uuid                            AS org_id,
        'HTL-' || lpad((1 + floor(random() * 40))::int::text, 3, '0')      AS hotel_id,
        (ARRAY['delhi', 'mumbai', 'bangalore', 'hyderabad',
               'chennai', 'kolkata', 'pune', 'goa'])[1 + floor(random() * 8)::int] AS city,
        now() - (random() * 180) * INTERVAL '1 day'                        AS created_at,
        floor(random() * 60)::int                                          AS lead_days,
        1 + floor(random() * 6)::int                                       AS nights,
        1500 + random() * 8500                                             AS price_per_night,
        random()                                                           AS r
    FROM generate_series(1, 2000)
) AS s;

INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT id,
       'booking_created',
       jsonb_build_object('hotel_id', hotel_id, 'city', city, 'amount', amount),
       created_at
FROM hotel_bookings
WHERE random() < 0.7;

INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT id,
       'payment_received',
       jsonb_build_object(
           'amount', amount,
           'method', (ARRAY['upi', 'card', 'netbanking'])[1 + floor(random() * 3)::int]
       ),
       created_at + INTERVAL '10 minutes'
FROM hotel_bookings
WHERE status IN ('confirmed', 'completed');

INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT id,
       'booking_cancelled',
       jsonb_build_object(
           'reason', (ARRAY['customer_request', 'payment_failed', 'hotel_unavailable'])[1 + floor(random() * 3)::int]
       ),
       created_at + INTERVAL '2 hours'
FROM hotel_bookings
WHERE status = 'cancelled';

INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT id,
       'checked_out',
       jsonb_build_object('checkout_date', checkout_date),
       checkout_date::timestamp + INTERVAL '11 hours'
FROM hotel_bookings
WHERE status = 'completed';

VACUUM ANALYZE hotel_bookings;
VACUUM ANALYZE booking_events;
