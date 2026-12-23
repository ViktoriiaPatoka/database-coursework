-- ============================================================================
-- ДОДАТОК: демонстраційні потяги, вагони, місця та рейси на 15 днів
-- Працює без створення постійних або тимчасових таблиць.
-- Додає 20 нових потягів і розширює п'ять початкових; повторний запуск не дублює записи.
USE zhd_kasa;

-- Реєструємо 25 потягів: 20 нових і 5 початкових, якщо їх ще немає.
INSERT INTO
  train (
    category_id,
    train_number,
    route_name,
    departure_station,
    arrival_station,
    travel_time
  )
SELECT
  tc.category_id,
  s.train_number,
  s.route_name,
  s.departure_station,
  s.arrival_station,
  s.travel_time
FROM
  (
    SELECT
      '063О' AS train_number,
      'Харків-Пас. - Київ-Пас.' AS route_name,
      'Харків-Пас.' AS departure_station,
      'Київ-Пас.' AS arrival_station,
      'Нічний швидкий' AS category_name,
      '08 год 30 хв' AS travel_time,
      '21:30:00' AS departure_time,
      510 AS duration_minutes
    UNION ALL
    SELECT
      '724К',
      'Харків-Пас. - Дніпро-Головний',
      'Харків-Пас.',
      'Дніпро-Головний',
      'Інтерсіті+',
      '04 год 15 хв',
      '07:20:00',
      255
    UNION ALL
    SELECT
      '017Х',
      'Дніпро-Головний - Львів',
      'Дніпро-Головний',
      'Львів',
      'Нічний швидкий',
      '16 год 40 хв',
      '18:10:00',
      1000
    UNION ALL
    SELECT
      '105К',
      'Київ-Пас. - Одеса-Головна',
      'Київ-Пас.',
      'Одеса-Головна',
      'Нічний швидкий',
      '09 год 20 хв',
      '20:30:00',
      560
    UNION ALL
    SELECT
      '007Ш',
      'Київ-Пас. - Львів',
      'Київ-Пас.',
      'Львів',
      'Нічний швидкий',
      '07 год 10 хв',
      '21:00:00',
      430
    UNION ALL
    SELECT
      '201К',
      'Київ-Пас. - Львів',
      'Київ-Пас.',
      'Львів',
      'Нічний швидкий',
      '07 год 40 хв',
      '21:20:00',
      460
    UNION ALL
    SELECT
      '203К',
      'Львів - Київ-Пас.',
      'Львів',
      'Київ-Пас.',
      'Нічний швидкий',
      '07 год 50 хв',
      '21:40:00',
      470
    UNION ALL
    SELECT
      '701К',
      'Київ-Пас. - Львів Інтерсіті',
      'Київ-Пас.',
      'Львів',
      'Інтерсіті+',
      '05 год 55 хв',
      '06:20:00',
      355
    UNION ALL
    SELECT
      '703К',
      'Львів - Київ-Пас. Інтерсіті',
      'Львів',
      'Київ-Пас.',
      'Інтерсіті+',
      '06 год 05 хв',
      '06:35:00',
      365
    UNION ALL
    SELECT
      '205К',
      'Київ-Пас. - Одеса-Головна',
      'Київ-Пас.',
      'Одеса-Головна',
      'Нічний швидкий',
      '08 год 20 хв',
      '22:10:00',
      500
    UNION ALL
    SELECT
      '207К',
      'Одеса-Головна - Київ-Пас.',
      'Одеса-Головна',
      'Київ-Пас.',
      'Нічний швидкий',
      '08 год 25 хв',
      '21:50:00',
      505
    UNION ALL
    SELECT
      '209К',
      'Київ-Пас. - Дніпро-Головний',
      'Київ-Пас.',
      'Дніпро-Головний',
      'Інтерсіті+',
      '05 год 20 хв',
      '07:00:00',
      320
    UNION ALL
    SELECT
      '211К',
      'Дніпро-Головний - Київ-Пас.',
      'Дніпро-Головний',
      'Київ-Пас.',
      'Інтерсіті+',
      '05 год 25 хв',
      '07:15:00',
      325
    UNION ALL
    SELECT
      '213К',
      'Київ-Пас. - Харків-Пас.',
      'Київ-Пас.',
      'Харків-Пас.',
      'Нічний швидкий',
      '07 год 15 хв',
      '22:30:00',
      435
    UNION ALL
    SELECT
      '215К',
      'Харків-Пас. - Київ-Пас.',
      'Харків-Пас.',
      'Київ-Пас.',
      'Нічний швидкий',
      '07 год 20 хв',
      '21:55:00',
      440
    UNION ALL
    SELECT
      '217К',
      'Київ-Пас. - Запоріжжя I',
      'Київ-Пас.',
      'Запоріжжя I',
      'Нічний швидкий',
      '09 год 10 хв',
      '21:15:00',
      550
    UNION ALL
    SELECT
      '219К',
      'Запоріжжя I - Київ-Пас.',
      'Запоріжжя I',
      'Київ-Пас.',
      'Нічний швидкий',
      '09 год 00 хв',
      '20:50:00',
      540
    UNION ALL
    SELECT
      '221К',
      'Київ-Пас. - Ужгород',
      'Київ-Пас.',
      'Ужгород',
      'Нічний швидкий',
      '13 год 30 хв',
      '19:30:00',
      810
    UNION ALL
    SELECT
      '223К',
      'Ужгород - Київ-Пас.',
      'Ужгород',
      'Київ-Пас.',
      'Нічний швидкий',
      '13 год 40 хв',
      '18:50:00',
      820
    UNION ALL
    SELECT
      '225К',
      'Київ-Пас. - Івано-Франківськ',
      'Київ-Пас.',
      'Івано-Франківськ',
      'Нічний швидкий',
      '10 год 15 хв',
      '20:40:00',
      615
    UNION ALL
    SELECT
      '227К',
      'Івано-Франківськ - Київ-Пас.',
      'Івано-Франківськ',
      'Київ-Пас.',
      'Нічний швидкий',
      '10 год 20 хв',
      '20:10:00',
      620
    UNION ALL
    SELECT
      '229К',
      'Київ-Пас. - Чернівці',
      'Київ-Пас.',
      'Чернівці',
      'Нічний швидкий',
      '11 год 30 хв',
      '19:45:00',
      690
    UNION ALL
    SELECT
      '231К',
      'Чернівці - Київ-Пас.',
      'Чернівці',
      'Київ-Пас.',
      'Нічний швидкий',
      '11 год 35 хв',
      '19:10:00',
      695
    UNION ALL
    SELECT
      '233К',
      'Харків-Пас. - Львів',
      'Харків-Пас.',
      'Львів',
      'Нічний швидкий',
      '18 год 00 хв',
      '17:30:00',
      1080
    UNION ALL
    SELECT
      '235К',
      'Львів - Харків-Пас.',
      'Львів',
      'Харків-Пас.',
      'Нічний швидкий',
      '18 год 10 хв',
      '16:50:00',
      1090
  ) AS s
  JOIN train_category tc ON tc.category_name = s.category_name
  LEFT JOIN train existing ON existing.train_number = s.train_number
WHERE
  existing.train_id IS NULL;

-- Додаємо зупинки для 20 нових маршрутів, пропускаючи вже записані порядки зупинок.
-- Перезаписуємо зупинки чотирьох маршрутів, щоб виправлення застосувалося і при повторному запуску.
DELETE rs
FROM route_station rs
JOIN train t ON t.train_id = rs.train_id
WHERE t.train_number IN ('217К', '219К', '221К', '225К');

INSERT INTO
  route_station (
    train_id,
    station_name,
    stop_order,
    arrival_time,
    departure_time,
    stop_duration_minutes,
    distance_from_start_km
  )
SELECT
  t.train_id,
  s.station_name,
  s.stop_order,
  s.arrival_time,
  s.departure_time,
  s.stop_duration_minutes,
  s.distance_from_start_km
FROM
  (
    SELECT
      '201К' AS train_number,
      'Київ-Пас.' AS station_name,
      1 AS stop_order,
      NULL AS arrival_time,
      '21:20:00' AS departure_time,
      0 AS stop_duration_minutes,
      0 AS distance_from_start_km
    UNION ALL
    SELECT
      '201К',
      'Вінниця',
      2,
      '00:25:00',
      '00:30:00',
      5,
      220
    UNION ALL
    SELECT
      '201К',
      'Хмельницький',
      3,
      '02:00:00',
      '02:05:00',
      5,
      366
    UNION ALL
    SELECT
      '201К',
      'Тернопіль',
      4,
      '04:10:00',
      '04:15:00',
      5,
      486
    UNION ALL
    SELECT
      '201К',
      'Львів',
      5,
      '05:00:00',
      NULL,
      0,
      540
    UNION ALL
    SELECT
      '203К',
      'Львів',
      1,
      NULL,
      '21:40:00',
      0,
      0
    UNION ALL
    SELECT
      '203К',
      'Тернопіль',
      2,
      '22:35:00',
      '22:40:00',
      5,
      154
    UNION ALL
    SELECT
      '203К',
      'Хмельницький',
      3,
      '00:40:00',
      '00:45:00',
      5,
      274
    UNION ALL
    SELECT
      '203К',
      'Вінниця',
      4,
      '02:15:00',
      '02:20:00',
      5,
      420
    UNION ALL
    SELECT
      '203К',
      'Київ-Пас.',
      5,
      '05:30:00',
      NULL,
      0,
      540
    UNION ALL
    SELECT
      '701К',
      'Київ-Пас.',
      1,
      NULL,
      '06:20:00',
      0,
      0
    UNION ALL
    SELECT
      '701К',
      'Вінниця',
      2,
      '08:20:00',
      '08:25:00',
      5,
      220
    UNION ALL
    SELECT
      '701К',
      'Хмельницький',
      3,
      '09:40:00',
      '09:45:00',
      5,
      366
    UNION ALL
    SELECT
      '701К',
      'Тернопіль',
      4,
      '11:05:00',
      '11:10:00',
      5,
      486
    UNION ALL
    SELECT
      '701К',
      'Львів',
      5,
      '12:15:00',
      NULL,
      0,
      540
    UNION ALL
    SELECT
      '703К',
      'Львів',
      1,
      NULL,
      '06:35:00',
      0,
      0
    UNION ALL
    SELECT
      '703К',
      'Тернопіль',
      2,
      '07:45:00',
      '07:50:00',
      5,
      154
    UNION ALL
    SELECT
      '703К',
      'Хмельницький',
      3,
      '09:10:00',
      '09:15:00',
      5,
      274
    UNION ALL
    SELECT
      '703К',
      'Вінниця',
      4,
      '10:30:00',
      '10:35:00',
      5,
      420
    UNION ALL
    SELECT
      '703К',
      'Київ-Пас.',
      5,
      '12:40:00',
      NULL,
      0,
      540
    UNION ALL
    SELECT
      '205К',
      'Київ-Пас.',
      1,
      NULL,
      '22:10:00',
      0,
      0
    UNION ALL
    SELECT
      '205К',
      'Вінниця',
      2,
      '00:25:00',
      '00:30:00',
      5,
      220
    UNION ALL
    SELECT
      '205К',
      'Жмеринка',
      3,
      '01:20:00',
      '01:25:00',
      5,
      290
    UNION ALL
    SELECT
      '205К',
      'Подільськ',
      4,
      '05:30:00',
      '05:35:00',
      5,
      430
    UNION ALL
    SELECT
      '205К',
      'Одеса-Головна',
      5,
      '06:30:00',
      NULL,
      0,
      475
    UNION ALL
    SELECT
      '207К',
      'Одеса-Головна',
      1,
      NULL,
      '21:50:00',
      0,
      0
    UNION ALL
    SELECT
      '207К',
      'Подільськ',
      2,
      '22:50:00',
      '22:55:00',
      5,
      45
    UNION ALL
    SELECT
      '207К',
      'Жмеринка',
      3,
      '03:00:00',
      '03:05:00',
      5,
      185
    UNION ALL
    SELECT
      '207К',
      'Вінниця',
      4,
      '04:00:00',
      '04:05:00',
      5,
      255
    UNION ALL
    SELECT
      '207К',
      'Київ-Пас.',
      5,
      '06:15:00',
      NULL,
      0,
      475
    UNION ALL
    SELECT
      '209К',
      'Київ-Пас.',
      1,
      NULL,
      '07:00:00',
      0,
      0
    UNION ALL
    SELECT
      '209К',
      'Миргород',
      2,
      '09:10:00',
      '09:15:00',
      5,
      250
    UNION ALL
    SELECT
      '209К',
      'Полтава-Київська',
      3,
      '10:15:00',
      '10:20:00',
      5,
      343
    UNION ALL
    SELECT
      '209К',
      'Дніпро-Головний',
      4,
      '12:20:00',
      NULL,
      0,
      533
    UNION ALL
    SELECT
      '211К',
      'Дніпро-Головний',
      1,
      NULL,
      '07:15:00',
      0,
      0
    UNION ALL
    SELECT
      '211К',
      'Полтава-Київська',
      2,
      '09:15:00',
      '09:20:00',
      5,
      190
    UNION ALL
    SELECT
      '211К',
      'Миргород',
      3,
      '10:20:00',
      '10:25:00',
      5,
      283
    UNION ALL
    SELECT
      '211К',
      'Київ-Пас.',
      4,
      '12:40:00',
      NULL,
      0,
      533
    UNION ALL
    SELECT
      '213К',
      'Київ-Пас.',
      1,
      NULL,
      '22:30:00',
      0,
      0
    UNION ALL
    SELECT
      '213К',
      'Полтава-Київська',
      2,
      '02:00:00',
      '02:05:00',
      5,
      343
    UNION ALL
    SELECT
      '213К',
      'Харків-Пас.',
      3,
      '05:45:00',
      NULL,
      0,
      486
    UNION ALL
    SELECT
      '215К',
      'Харків-Пас.',
      1,
      NULL,
      '21:55:00',
      0,
      0
    UNION ALL
    SELECT
      '215К',
      'Полтава-Київська',
      2,
      '01:30:00',
      '01:35:00',
      5,
      143
    UNION ALL
    SELECT
      '215К',
      'Київ-Пас.',
      3,
      '05:15:00',
      NULL,
      0,
      486
    UNION ALL
    SELECT
      '217К',
      'Київ-Пас.',
      1,
      NULL,
      '21:15:00',
      0,
      0
    UNION ALL
    SELECT
      '217К',
      'Полтава-Київська',
      2,
      '00:05:00',
      '00:10:00',
      5,
      143
    UNION ALL
    SELECT
      '217К',
      'Дніпро-Головний',
      3,
      '03:40:00',
      '03:50:00',
      10,
      490
    UNION ALL
    SELECT
      '217К',
      'Запоріжжя I',
      4,
      '06:25:00',
      NULL,
      0,
      550
    UNION ALL
    SELECT
      '223К',
      'Ужгород',
      1,
      NULL,
      '18:50:00',
      0,
      0
    UNION ALL
    SELECT
      '223К',
      'Стрий',
      2,
      '23:15:00',
      '23:20:00',
      5,
      230
    UNION ALL
    SELECT
      '223К',
      'Львів',
      3,
      '00:20:00',
      '00:30:00',
      10,
      310
    UNION ALL
    SELECT
      '223К',
      'Вінниця',
      4,
      '05:45:00',
      '05:50:00',
      5,
      630
    UNION ALL
    SELECT
      '223К',
      'Київ-Пас.',
      5,
      '08:30:00',
      NULL,
      0,
      850
    UNION ALL
    SELECT
      '221К',
      'Київ-Пас.',
      1,
      NULL,
      '19:30:00',
      0,
      0
    UNION ALL
    SELECT
      '221К',
      'Вінниця',
      2,
      '23:00:00',
      '23:05:00',
      5,
      220
    UNION ALL
    SELECT
      '221К',
      'Львів',
      3,
      '03:20:00',
      '03:30:00',
      10,
      540
    UNION ALL
    SELECT
      '221К',
      'Стрий',
      4,
      '06:00:00',
      '06:05:00',
      5,
      620
    UNION ALL
    SELECT
      '221К',
      'Ужгород',
      5,
      '09:00:00',
      NULL,
      0,
      810
    UNION ALL
    SELECT
      '219К',
      'Запоріжжя I',
      1,
      NULL,
      '20:50:00',
      0,
      0
    UNION ALL
    SELECT
      '219К',
      'Київ-Пас.',
      2,
      '05:50:00',
      NULL,
      0,
      540
    UNION ALL
    SELECT
      '225К',
      'Київ-Пас.',
      1,
      NULL,
      '20:40:00',
      0,
      0
    UNION ALL
    SELECT
      '225К',
      'Івано-Франківськ',
      2,
      '06:55:00',
      NULL,
      0,
      615
    UNION ALL
    SELECT
      '227К',
      'Івано-Франківськ',
      1,
      NULL,
      '20:10:00',
      0,
      0
    UNION ALL
    SELECT
      '227К',
      'Львів',
      2,
      '23:30:00',
      '23:40:00',
      10,
      110
    UNION ALL
    SELECT
      '227К',
      'Вінниця',
      3,
      '04:00:00',
      '04:05:00',
      5,
      430
    UNION ALL
    SELECT
      '227К',
      'Київ-Пас.',
      4,
      '06:30:00',
      NULL,
      0,
      650
    UNION ALL
    SELECT
      '229К',
      'Київ-Пас.',
      1,
      NULL,
      '19:45:00',
      0,
      0
    UNION ALL
    SELECT
      '229К',
      'Вінниця',
      2,
      '22:10:00',
      '22:15:00',
      5,
      220
    UNION ALL
    SELECT
      '229К',
      'Хмельницький',
      3,
      '23:40:00',
      '23:45:00',
      5,
      366
    UNION ALL
    SELECT
      '229К',
      'Чернівці',
      4,
      '07:15:00',
      NULL,
      0,
      540
    UNION ALL
    SELECT
      '231К',
      'Чернівці',
      1,
      NULL,
      '19:10:00',
      0,
      0
    UNION ALL
    SELECT
      '231К',
      'Хмельницький',
      2,
      '02:15:00',
      '02:20:00',
      5,
      174
    UNION ALL
    SELECT
      '231К',
      'Вінниця',
      3,
      '03:45:00',
      '03:50:00',
      5,
      320
    UNION ALL
    SELECT
      '231К',
      'Київ-Пас.',
      4,
      '06:45:00',
      NULL,
      0,
      540
    UNION ALL
    SELECT
      '233К',
      'Харків-Пас.',
      1,
      NULL,
      '17:30:00',
      0,
      0
    UNION ALL
    SELECT
      '233К',
      'Полтава-Київська',
      2,
      '20:00:00',
      '20:05:00',
      5,
      143
    UNION ALL
    SELECT
      '233К',
      'Київ-Пас.',
      3,
      '23:45:00',
      '23:55:00',
      10,
      486
    UNION ALL
    SELECT
      '233К',
      'Тернопіль',
      4,
      '08:00:00',
      '08:05:00',
      5,
      1020
    UNION ALL
    SELECT
      '233К',
      'Львів',
      5,
      '11:30:00',
      NULL,
      0,
      1250
    UNION ALL
    SELECT
      '235К',
      'Львів',
      1,
      NULL,
      '16:50:00',
      0,
      0
    UNION ALL
    SELECT
      '235К',
      'Тернопіль',
      2,
      '18:00:00',
      '18:05:00',
      5,
      154
    UNION ALL
    SELECT
      '235К',
      'Київ-Пас.',
      3,
      '02:10:00',
      '02:20:00',
      10,
      764
    UNION ALL
    SELECT
      '235К',
      'Полтава-Київська',
      4,
      '06:00:00',
      '06:05:00',
      5,
      1107
    UNION ALL
    SELECT
      '235К',
      'Харків-Пас.',
      5,
      '11:00:00',
      NULL,
      0,
      1250
  ) AS s
  JOIN train t ON t.train_number = s.train_number
  LEFT JOIN route_station existing ON existing.train_id = t.train_id
  AND existing.stop_order = s.stop_order
WHERE
  existing.route_station_id IS NULL;

-- Доводимо кожен із цих потягів до 8 вагонів, використовуючи типи вагонів із наявного довідника.
INSERT INTO
  carriage (
    train_id,
    carriage_type_id,
    carriage_number_in_train,
    factory_number,
    build_year,
    last_inspection_date,
    status
  )
SELECT
  t.train_id,
  ct.carriage_type_id,
  n.n,
  CONCAT('DEMO-', t.train_id, '-', LPAD(n.n, 2, '0')),
  2018 + MOD(t.train_id + n.n, 7),
  CURDATE(),
  'справний'
FROM
  train t
  JOIN (
    SELECT
      1 AS n
    UNION ALL
    SELECT
      2
    UNION ALL
    SELECT
      3
    UNION ALL
    SELECT
      4
    UNION ALL
    SELECT
      5
    UNION ALL
    SELECT
      6
    UNION ALL
    SELECT
      7
    UNION ALL
    SELECT
      8
  ) AS n ON n.n BETWEEN 1 AND 8
  JOIN train_category category ON category.category_id = t.category_id
  JOIN carriage_type ct ON ct.type_name = CASE
    WHEN category.category_name = 'Інтерсіті+' THEN CASE n.n
      WHEN 1 THEN '1-й клас'
      WHEN 2 THEN '1-й клас'
      WHEN 3 THEN '1-й клас'
      WHEN 4 THEN '2-й клас'
      WHEN 5 THEN '2-й клас'
      WHEN 6 THEN '2-й клас'
      WHEN 7 THEN '2-й клас'
      ELSE '2-й клас'
    END
    ELSE CASE n.n
      WHEN 1 THEN 'Купе'
      WHEN 2 THEN 'Купе'
      WHEN 3 THEN 'Купе'
      WHEN 4 THEN 'Плацкарт'
      WHEN 5 THEN 'Плацкарт'
      WHEN 6 THEN 'Плацкарт'
      WHEN 7 THEN 'Люкс'
      ELSE 'Плацкарт'
    END
  END
  LEFT JOIN carriage existing ON existing.train_id = t.train_id
  AND existing.carriage_number_in_train = n.n
WHERE
  t.train_number IN (
    '063О',
    '724К',
    '017Х',
    '105К',
    '007Ш',
    '201К',
    '203К',
    '701К',
    '703К',
    '205К',
    '207К',
    '209К',
    '211К',
    '213К',
    '215К',
    '217К',
    '219К',
    '221К',
    '223К',
    '225К',
    '227К',
    '229К',
    '231К',
    '233К',
    '235К'
  )
  AND existing.carriage_id IS NULL;

-- Створюємо по 24 місця у кожному вагоні; уже наявні номери місць пропускаються.
INSERT IGNORE INTO
  seat (
    carriage_id,
    seat_number,
    seat_location,
    seat_type,
    floor_number,
    is_accessible_for_disabled,
    price,
    is_available
  )
SELECT
  c.carriage_id,
  n.n,
  CASE
    WHEN ct.type_name IN ('1-й клас', '2-й клас') THEN 'сидяче'
    WHEN MOD(n.n, 2) = 0 THEN 'верхнє'
    ELSE 'нижнє'
  END,
  'стандартне',
  1,
  0,
  CASE ct.type_name
    WHEN 'Плацкарт' THEN 420 + IF(MOD(n.n, 2) = 1, 25, 0)
    WHEN 'Купе' THEN 620 + IF(MOD(n.n, 2) = 1, 35, 0)
    WHEN 'Люкс' THEN 1050
    WHEN '1-й клас' THEN 850
    ELSE 600
  END,
  1
FROM
  carriage c
  JOIN train t ON t.train_id = c.train_id
  JOIN carriage_type ct ON ct.carriage_type_id = c.carriage_type_id
  JOIN (
    SELECT
      1 AS n
    UNION ALL
    SELECT
      2
    UNION ALL
    SELECT
      3
    UNION ALL
    SELECT
      4
    UNION ALL
    SELECT
      5
    UNION ALL
    SELECT
      6
    UNION ALL
    SELECT
      7
    UNION ALL
    SELECT
      8
    UNION ALL
    SELECT
      9
    UNION ALL
    SELECT
      10
    UNION ALL
    SELECT
      11
    UNION ALL
    SELECT
      12
    UNION ALL
    SELECT
      13
    UNION ALL
    SELECT
      14
    UNION ALL
    SELECT
      15
    UNION ALL
    SELECT
      16
    UNION ALL
    SELECT
      17
    UNION ALL
    SELECT
      18
    UNION ALL
    SELECT
      19
    UNION ALL
    SELECT
      20
    UNION ALL
    SELECT
      21
    UNION ALL
    SELECT
      22
    UNION ALL
    SELECT
      23
    UNION ALL
    SELECT
      24
  ) AS n ON n.n BETWEEN 1 AND 24
WHERE
  t.train_number IN (
    '063О',
    '724К',
    '017Х',
    '105К',
    '007Ш',
    '201К',
    '203К',
    '701К',
    '703К',
    '205К',
    '207К',
    '209К',
    '211К',
    '213К',
    '215К',
    '217К',
    '219К',
    '221К',
    '223К',
    '225К',
    '227К',
    '229К',
    '231К',
    '233К',
    '235К'
  );

-- Створюємо щоденні рейси на наступні 15 днів: по одному на кожен із 25 потягів.
-- Якщо на потяг і дату вже є запланований рейс, повторно його не додаємо.
-- Оновлюємо вже створені заплановані рейси, щоб повторний запуск виправив старий час.
UPDATE trip tp
JOIN train tr ON tr.train_id = tp.train_id
SET
  tp.departure_datetime = TIMESTAMP(
    DATE(tp.departure_datetime),
    CASE tr.train_number
      WHEN '063О' THEN '08:30:00'
      WHEN '724К' THEN '06:10:00'
      WHEN '017Х' THEN '12:00:00'
      WHEN '007Ш' THEN '10:30:00'
      ELSE TIME(tp.departure_datetime)
    END
  ),
  tp.arrival_datetime = DATE_ADD(
    TIMESTAMP(
      DATE(tp.departure_datetime),
      CASE tr.train_number
        WHEN '063О' THEN '08:30:00'
        WHEN '724К' THEN '06:10:00'
        WHEN '017Х' THEN '12:00:00'
        WHEN '007Ш' THEN '10:30:00'
        ELSE TIME(tp.departure_datetime)
      END
    ),
    INTERVAL (CASE tr.train_number
      WHEN '063О' THEN 510
      WHEN '724К' THEN 255
      WHEN '017Х' THEN 1000
      WHEN '007Ш' THEN 430
      ELSE TIMESTAMPDIFF(MINUTE, tp.departure_datetime, tp.arrival_datetime)
    END) MINUTE
  )
WHERE tr.train_number IN ('063О', '724К', '017Х', '007Ш')
  AND tp.status = 'заплановано'
  AND DATE(tp.departure_datetime) > CURDATE()
  AND DATE(tp.departure_datetime) <= DATE_ADD(CURDATE(), INTERVAL 15 DAY);

INSERT INTO
  trip (
    train_id,
    departure_datetime,
    arrival_datetime,
    status
  )
SELECT
  t.train_id,
  TIMESTAMP(
    DATE_ADD(CURDATE(), INTERVAL d.day_number DAY),
    s.departure_time
  ),
  DATE_ADD(
    TIMESTAMP(
      DATE_ADD(CURDATE(), INTERVAL d.day_number DAY),
      s.departure_time
    ),
    INTERVAL s.duration_minutes MINUTE
  ),
  'заплановано'
FROM
  (
    SELECT
      '063О' AS train_number,
      'Харків-Пас. - Київ-Пас.' AS route_name,
      'Харків-Пас.' AS departure_station,
      'Київ-Пас.' AS arrival_station,
      'Нічний швидкий' AS category_name,
      '08 год 30 хв' AS travel_time,
      '08:30:00' AS departure_time,
      510 AS duration_minutes
    UNION ALL
    SELECT
      '724К',
      'Харків-Пас. - Дніпро-Головний',
      'Харків-Пас.',
      'Дніпро-Головний',
      'Інтерсіті+',
      '04 год 15 хв',
      '06:10:00',
      255
    UNION ALL
    SELECT
      '017Х',
      'Дніпро-Головний - Львів',
      'Дніпро-Головний',
      'Львів',
      'Нічний швидкий',
      '16 год 40 хв',
      '12:00:00',
      1000
    UNION ALL
    SELECT
      '105К',
      'Київ-Пас. - Одеса-Головна',
      'Київ-Пас.',
      'Одеса-Головна',
      'Нічний швидкий',
      '09 год 20 хв',
      '20:30:00',
      560
    UNION ALL
    SELECT
      '007Ш',
      'Київ-Пас. - Львів',
      'Київ-Пас.',
      'Львів',
      'Нічний швидкий',
      '07 год 10 хв',
      '10:30:00',
      430
    UNION ALL
    SELECT
      '201К',
      'Київ-Пас. - Львів',
      'Київ-Пас.',
      'Львів',
      'Нічний швидкий',
      '07 год 40 хв',
      '21:20:00',
      460
    UNION ALL
    SELECT
      '203К',
      'Львів - Київ-Пас.',
      'Львів',
      'Київ-Пас.',
      'Нічний швидкий',
      '07 год 50 хв',
      '21:40:00',
      470
    UNION ALL
    SELECT
      '701К',
      'Київ-Пас. - Львів Інтерсіті',
      'Київ-Пас.',
      'Львів',
      'Інтерсіті+',
      '05 год 55 хв',
      '06:20:00',
      355
    UNION ALL
    SELECT
      '703К',
      'Львів - Київ-Пас. Інтерсіті',
      'Львів',
      'Київ-Пас.',
      'Інтерсіті+',
      '06 год 05 хв',
      '06:35:00',
      365
    UNION ALL
    SELECT
      '205К',
      'Київ-Пас. - Одеса-Головна',
      'Київ-Пас.',
      'Одеса-Головна',
      'Нічний швидкий',
      '08 год 20 хв',
      '22:10:00',
      500
    UNION ALL
    SELECT
      '207К',
      'Одеса-Головна - Київ-Пас.',
      'Одеса-Головна',
      'Київ-Пас.',
      'Нічний швидкий',
      '08 год 25 хв',
      '21:50:00',
      505
    UNION ALL
    SELECT
      '209К',
      'Київ-Пас. - Дніпро-Головний',
      'Київ-Пас.',
      'Дніпро-Головний',
      'Інтерсіті+',
      '05 год 20 хв',
      '07:00:00',
      320
    UNION ALL
    SELECT
      '211К',
      'Дніпро-Головний - Київ-Пас.',
      'Дніпро-Головний',
      'Київ-Пас.',
      'Інтерсіті+',
      '05 год 25 хв',
      '07:15:00',
      325
    UNION ALL
    SELECT
      '213К',
      'Київ-Пас. - Харків-Пас.',
      'Київ-Пас.',
      'Харків-Пас.',
      'Нічний швидкий',
      '07 год 15 хв',
      '22:30:00',
      435
    UNION ALL
    SELECT
      '215К',
      'Харків-Пас. - Київ-Пас.',
      'Харків-Пас.',
      'Київ-Пас.',
      'Нічний швидкий',
      '07 год 20 хв',
      '21:55:00',
      440
    UNION ALL
    SELECT
      '217К',
      'Київ-Пас. - Запоріжжя I',
      'Київ-Пас.',
      'Запоріжжя I',
      'Нічний швидкий',
      '09 год 10 хв',
      '21:15:00',
      550
    UNION ALL
    SELECT
      '219К',
      'Запоріжжя I - Київ-Пас.',
      'Запоріжжя I',
      'Київ-Пас.',
      'Нічний швидкий',
      '09 год 00 хв',
      '20:50:00',
      540
    UNION ALL
    SELECT
      '221К',
      'Київ-Пас. - Ужгород',
      'Київ-Пас.',
      'Ужгород',
      'Нічний швидкий',
      '13 год 30 хв',
      '19:30:00',
      810
    UNION ALL
    SELECT
      '223К',
      'Ужгород - Київ-Пас.',
      'Ужгород',
      'Київ-Пас.',
      'Нічний швидкий',
      '13 год 40 хв',
      '18:50:00',
      820
    UNION ALL
    SELECT
      '225К',
      'Київ-Пас. - Івано-Франківськ',
      'Київ-Пас.',
      'Івано-Франківськ',
      'Нічний швидкий',
      '10 год 15 хв',
      '20:40:00',
      615
    UNION ALL
    SELECT
      '227К',
      'Івано-Франківськ - Київ-Пас.',
      'Івано-Франківськ',
      'Київ-Пас.',
      'Нічний швидкий',
      '10 год 20 хв',
      '20:10:00',
      620
    UNION ALL
    SELECT
      '229К',
      'Київ-Пас. - Чернівці',
      'Київ-Пас.',
      'Чернівці',
      'Нічний швидкий',
      '11 год 30 хв',
      '19:45:00',
      690
    UNION ALL
    SELECT
      '231К',
      'Чернівці - Київ-Пас.',
      'Чернівці',
      'Київ-Пас.',
      'Нічний швидкий',
      '11 год 35 хв',
      '19:10:00',
      695
    UNION ALL
    SELECT
      '233К',
      'Харків-Пас. - Львів',
      'Харків-Пас.',
      'Львів',
      'Нічний швидкий',
      '18 год 00 хв',
      '17:30:00',
      1080
    UNION ALL
    SELECT
      '235К',
      'Львів - Харків-Пас.',
      'Львів',
      'Харків-Пас.',
      'Нічний швидкий',
      '18 год 10 хв',
      '16:50:00',
      1090
  ) AS s
  JOIN train t ON t.train_number = s.train_number
  CROSS JOIN (
    SELECT
      1 AS day_number
    UNION ALL
    SELECT
      2
    UNION ALL
    SELECT
      3
    UNION ALL
    SELECT
      4
    UNION ALL
    SELECT
      5
    UNION ALL
    SELECT
      6
    UNION ALL
    SELECT
      7
    UNION ALL
    SELECT
      8
    UNION ALL
    SELECT
      9
    UNION ALL
    SELECT
      10
    UNION ALL
    SELECT
      11
    UNION ALL
    SELECT
      12
    UNION ALL
    SELECT
      13
    UNION ALL
    SELECT
      14
    UNION ALL
    SELECT
      15
  ) AS d
  LEFT JOIN trip existing ON existing.train_id = t.train_id
  AND DATE(existing.departure_datetime) = DATE_ADD(CURDATE(), INTERVAL d.day_number DAY)
  AND existing.status = 'заплановано'
WHERE
  existing.trip_id IS NULL;
