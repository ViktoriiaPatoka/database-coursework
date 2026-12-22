-- 3.3.1 Виведення інформації з однієї таблиці
SELECT
  last_name,
  first_name,
  document_number,
  birth_date
FROM
  passenger;

-- 3.3.2 Форматування результатів виведення
SELECT
  first_name,
  'має прізвище',
  last_name
FROM
  passenger;

-- 3.3.3 Сортування даних (сортування квитків за датою та часом рейсу через таблицю trip згідно з 3НФ)
SELECT
  t.ticket_id,
  t.ticket_number,
  tr.departure_datetime,
  t.departure_station,
  t.arrival_station,
  t.fare_type,
  t.final_price
FROM
  ticket t
  JOIN trip tr ON t.trip_id = tr.trip_id
ORDER BY
  tr.departure_datetime ASC;

-- 3.3.4 Обмеження виведення рядків з використанням спеціальних операторів SQL (BETWEEN за датою рейсу)
SELECT
  t.ticket_id,
  t.ticket_number,
  tr.departure_datetime,
  t.departure_station,
  t.arrival_station,
  t.fare_type,
  t.final_price
FROM
  ticket t
  JOIN trip tr ON t.trip_id = tr.trip_id
WHERE
  tr.departure_datetime BETWEEN '2026-11-02 00:00:00' AND '2026-11-06 00:00:00';

-- 3.3.5 Обмеження виведення рядків з використанням обмеження на порожні значення
SELECT
  *
FROM
  passenger
WHERE
  email IS NOT NULL;

-- 3.3.6 Виведення даних з декількох таблиць
SELECT
  p.last_name,
  p.first_name,
  t.ticket_number,
  r.refund_receipt_number,
  r.refund_date_time,
  r.refund_amount
FROM
  passenger p
  INNER JOIN ticket t ON p.passenger_id = t.passenger_id
  INNER JOIN refund r ON t.ticket_id = r.ticket_id;

-- 3.3.7 Використання скалярних обчислень 
-- (та/або функцій роботи з рядками) 
-- при виведенні даних з однієї чи декількох таблиць
SELECT
  CONCAT(
    p.last_name,
    ' ',
    p.first_name,
    ' ',
    p.middle_name
  ),
  'повернув(-ла) квиток',
  r.refund_receipt_number,
  r.retention_amount + r.refund_amount 'загальна сума'
FROM
  passenger p
  INNER JOIN ticket t ON p.passenger_id = t.passenger_id
  INNER JOIN refund r ON t.ticket_id = r.ticket_id;

-- 3.3.8 Застосування декількох умов щодо обмеження виведення даних 
-- з використанням порівняння за маскою.
SELECT
  *
FROM
  passenger
WHERE
  email LIKE '%gmail.com'
  AND discount_category LIKE '%студент%';

-- 3.3.9 Застосування декількох умов щодо обмеження виведення даних з декількох таблиць
SELECT
  p.*,
  t.ticket_number,
  t.fare_type,
  t.final_price
FROM
  passenger p
  INNER JOIN ticket t ON p.passenger_id = t.passenger_id
WHERE
  (
    t.fare_type LIKE '%студентський%'
    OR t.fare_type LIKE '%дитячий%'
  )
  AND t.final_price < 400;

-- 3.3.10 Використання групових функцій 
SELECT
  MIN(purchase_date_time) purchase_min_date_time
FROM
  ticket;

-- 3.3.11 Застосування агрегатних функцій з використанням групування
SELECT
  t.fare_type,
  COUNT(DISTINCT p.passenger_id),
  COUNT(t.ticket_id),
  SUM(r.refund_amount)
FROM
  passenger p
  LEFT JOIN ticket t ON p.passenger_id = t.passenger_id
  LEFT JOIN refund r ON t.ticket_id = r.ticket_id
GROUP BY
  t.fare_type;

-- 3.3.12 Обмеження виведення груп
SELECT
  fare_type
FROM
  ticket
GROUP BY
  fare_type
HAVING
  COUNT(ticket_id) = 1;

-- 3.3.13 Обмеження виведення для  рядків і для груп із застосуванням групових функцій
SELECT
  p.*
FROM
  passenger p
  LEFT JOIN ticket t ON p.passenger_id = t.passenger_id
WHERE
  p.discount_category = 'студентський'
GROUP BY
  p.passenger_id
HAVING
  COUNT(ticket_id) <= 1;

-- 3.3.14 Поєднання таблиці самою із собою 
SELECT
  t1.departure_station,
  t1.ticket_number,
  t2.ticket_number
FROM
  ticket t1
  INNER JOIN ticket t2 ON t1.departure_station = t2.departure_station
WHERE
  t1.ticket_id < t2.ticket_id;

-- 3.3.15 Використання підзапитів
SELECT
  t.ticket_number,
  CONCAT(
    p.last_name,
    ' ',
    p.first_name,
    ' ',
    p.middle_name
  ),
  t.departure_station,
  t.arrival_station,
  t.final_price
FROM
  ticket t
  LEFT JOIN passenger p ON t.passenger_id = p.passenger_id
WHERE
  t.final_price = (
    SELECT
      MAX(final_price)
    FROM
      ticket
  );

-- 3.3.16 Використання співвіднесених підзапитів
SELECT
  t.fare_type,
  t.ticket_number,
  CONCAT(
    p.last_name,
    ' ',
    p.first_name,
    ' ',
    p.middle_name
  ),
  t.final_price
FROM
  ticket t
  LEFT JOIN passenger p ON t.passenger_id = p.passenger_id
WHERE
  t.final_price = (
    SELECT
      MAX(final_price)
    FROM
      ticket t1
    WHERE
      t1.fare_type = t.fare_type
  );

-- 3.3.17 Поєднання результатів виведення декількох запитів
SELECT
  t.ticket_number,
  t.departure_station,
  r.refund_receipt_number
FROM
  ticket t
  LEFT JOIN refund r ON t.ticket_id = r.ticket_id
WHERE
  r.refund_receipt_number IS NOT NULL
UNION
SELECT
  t.ticket_number,
  t.departure_station,
  'повернення немає'
FROM
  ticket t
  LEFT JOIN refund r ON t.ticket_id = r.ticket_id
WHERE
  r.refund_receipt_number IS NULL;

-- 3.3.18 Виведення даних за умови відсутності інформації про залежні об’єкти
SELECT
  CONCAT(
    p.last_name,
    ' ',
    p.first_name,
    ' ',
    p.middle_name
  ),
  p.phone_number,
  p.discount_category
FROM
  passenger p
  LEFT JOIN ticket t ON p.passenger_id = t.passenger_id
WHERE
  t.ticket_id IS NULL;

-- 3.3.19 Виведення даних за умови наявності обмеження з використанням ALL / ANY / SOME
SELECT
  t.ticket_number,
  t.fare_type,
  t.final_price
FROM
  ticket t
WHERE
  t.final_price > ALL (
    SELECT
      t1.final_price
    FROM
      ticket t1
    WHERE
      t1.fare_type = 'студентський'
  );