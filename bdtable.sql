-- Створюємо базу, якщо її ще немає, і вибираємо її для наступних команд.
CREATE DATABASE IF NOT EXISTS zhd_kasa;

USE zhd_kasa;

-- Тимчасово вимикаємо перевірку зв'язків, щоб видалити таблиці у правильному порядку.
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS refund;

DROP TABLE IF EXISTS ticket;

DROP TABLE IF EXISTS cash_shift;

DROP TABLE IF EXISTS cashier;

DROP TABLE IF EXISTS route_station;

DROP TABLE IF EXISTS seat;

DROP TABLE IF EXISTS carriage;

DROP TABLE IF EXISTS carriage_type;

DROP TABLE IF EXISTS trip;

DROP TABLE IF EXISTS train;

DROP TABLE IF EXISTS train_category;

DROP TABLE IF EXISTS passenger;

-- Вмикаємо перевірку зв'язків назад після видалення старих таблиць.
SET FOREIGN_KEY_CHECKS = 1;

-- Категорія потяга (сутність 1 за ER-моделлю записки)
CREATE TABLE train_category (
  category_id INT PRIMARY KEY AUTO_INCREMENT,
  category_name VARCHAR(80) NOT NULL UNIQUE,
  average_speed DECIMAL(6, 2) NOT NULL DEFAULT 80,
  service_description VARCHAR(300)
);

INSERT INTO
  train_category (category_name, average_speed, service_description)
VALUES
  (
    'Нічний швидкий',
    70,
    'Спальні місця, перевезення між містами'
  ),
  ('Інтерсіті+', 120, 'Швидкісне денне сполучення'),
  (
    'Приміський',
    55,
    'Регіональні пасажирські перевезення'
  );

-- Унікальність комбінації рейс/місце забезпечується транзакційним блокуванням
-- місця та перевіркою активного квитка, щоб зберігати історію повернених квитків.
-- 1. Таблиця пасажирів (згідно з Табл. 3.1 та Рис. 3.2 пояснювальної записки)
-- Включає birth_date для перевірки віку та права на дитячий тариф
CREATE TABLE passenger (
  passenger_id INT PRIMARY KEY AUTO_INCREMENT,
  last_name VARCHAR(100) NOT NULL,
  first_name VARCHAR(100) NOT NULL,
  middle_name VARCHAR(100),
  phone_number VARCHAR(20) NOT NULL,
  email VARCHAR(100),
  document_number VARCHAR(50) NOT NULL,
  discount_category VARCHAR(50) NOT NULL,
  birth_date DATE NOT NULL,
  UNIQUE KEY uq_passenger_document (document_number)
);

-- 2. Таблиця потягів (згідно з Табл. 3.1 пояснювальної записки)
CREATE TABLE train (
  train_id INT PRIMARY KEY AUTO_INCREMENT,
  category_id INT NOT NULL DEFAULT 1,
  train_number VARCHAR(20) NOT NULL UNIQUE,
  route_name VARCHAR(150) NOT NULL,
  departure_station VARCHAR(100) NOT NULL,
  arrival_station VARCHAR(100) NOT NULL,
  travel_time VARCHAR(50),
  CONSTRAINT fk_train_category FOREIGN KEY (category_id) REFERENCES train_category (category_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- 3. Таблиця конкретних рейсів (згідно з Табл. 3.1 та Рис. 3.2 пояснювальної записки)
-- Дата й час відправлення зберігаються тут (в 3НФ), щоб уникнути транзитивної залежності в ticket
CREATE TABLE trip (
  trip_id INT PRIMARY KEY AUTO_INCREMENT,
  train_id INT NOT NULL,
  departure_datetime DATETIME NOT NULL,
  arrival_datetime DATETIME NOT NULL,
  status VARCHAR(50) NOT NULL DEFAULT 'заплановано',
  UNIQUE KEY uq_trip_train_departure (train_id, departure_datetime),
  FOREIGN KEY (train_id) REFERENCES train (train_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- Зупинки та часи руху вздовж маршруту (сутність 3)
CREATE TABLE route_station (
  route_station_id INT PRIMARY KEY AUTO_INCREMENT,
  train_id INT NOT NULL,
  station_name VARCHAR(100) NOT NULL,
  stop_order INT NOT NULL,
  arrival_time TIME NULL,
  departure_time TIME NULL,
  stop_duration_minutes INT NOT NULL DEFAULT 0,
  distance_from_start_km DECIMAL(8, 2) NOT NULL DEFAULT 0,
  UNIQUE KEY uq_route_station_order (train_id, stop_order),
  FOREIGN KEY (train_id) REFERENCES train (train_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- 4. Таблиця типів вагонів (згідно з Табл. 3.1 пояснювальної записки)
CREATE TABLE carriage_type (
  carriage_type_id INT PRIMARY KEY AUTO_INCREMENT,
  type_name VARCHAR(50) NOT NULL, -- 'Плацкарт', 'Купе', 'Люкс'
  seats_capacity INT NOT NULL,
  bedding_cost DECIMAL(10, 2) NOT NULL DEFAULT 50.00,
  has_air_conditioning BOOLEAN NOT NULL DEFAULT 0,
  has_power_outlets BOOLEAN NOT NULL DEFAULT 0
);

-- 5. Таблиця вагонів у складі потяга (згідно з Табл. 3.1 пояснювальної записки)
CREATE TABLE carriage (
  carriage_id INT PRIMARY KEY AUTO_INCREMENT,
  train_id INT NOT NULL,
  carriage_type_id INT NOT NULL,
  carriage_number_in_train INT NOT NULL,
  factory_number VARCHAR(50),
  build_year INT,
  last_inspection_date DATE,
  status VARCHAR(50) DEFAULT 'справний',
  UNIQUE KEY uq_carriage_train_number (train_id, carriage_number_in_train),
  FOREIGN KEY (train_id) REFERENCES train (train_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  FOREIGN KEY (carriage_type_id) REFERENCES carriage_type (carriage_type_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- 6. Таблиця місць у вагоні (згідно з Табл. 3.1 пояснювальної записки)
CREATE TABLE seat (
  seat_id INT PRIMARY KEY AUTO_INCREMENT,
  carriage_id INT NOT NULL,
  seat_number INT NOT NULL,
  seat_location VARCHAR(50) NOT NULL, -- 'нижнє', 'верхнє'
  seat_type VARCHAR(50) DEFAULT 'стандартне',
  floor_number INT DEFAULT 1,
  is_accessible_for_disabled BOOLEAN DEFAULT 0,
  price DECIMAL(10, 2) NOT NULL,
  is_available BOOLEAN NOT NULL DEFAULT 1,
  UNIQUE KEY uq_seat_per_carriage (carriage_id, seat_number),
  FOREIGN KEY (carriage_id) REFERENCES carriage (carriage_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- Касир (сутність 9). password_hash можна заповнити при підключенні авторизації.
CREATE TABLE cashier (
  cashier_id INT PRIMARY KEY AUTO_INCREMENT,
  last_name VARCHAR(100) NOT NULL,
  first_name VARCHAR(100) NOT NULL,
  middle_name VARCHAR(100),
  employee_number VARCHAR(30) NOT NULL UNIQUE,
  position VARCHAR(80) NOT NULL DEFAULT 'касир',
  role ENUM('cashier', 'admin') NOT NULL DEFAULT 'cashier',
  password_hash VARCHAR(255) NULL,
  is_active BOOLEAN NOT NULL DEFAULT 1
);

INSERT INTO
  cashier (
    cashier_id,
    last_name,
    first_name,
    middle_name,
    employee_number,
    position,
    role,
    password_hash
  )
VALUES
  (
    1,
    'Демо',
    'Касир',
    NULL,
    'CASH-001',
    'касир',
    'admin',
    SHA2('admin123', 256)
  );

-- Касова зміна (сутність 10)
-- Поле active_cashier_id дорівнює ID касира лише для відкритої зміни.
-- Унікальний індекс на цьому полі не дозволяє відкрити дві зміни одному касиру.
CREATE TABLE cash_shift (
  shift_id INT PRIMARY KEY AUTO_INCREMENT,
  cashier_id INT NOT NULL,
  opened_at DATETIME NOT NULL,
  closed_at DATETIME NULL,
  opening_balance DECIMAL(10, 2) NOT NULL DEFAULT 0,
  closing_balance DECIMAL(10, 2) NULL,
  status ENUM('відкрита', 'закрита') NOT NULL DEFAULT 'відкрита',
  active_cashier_id INT GENERATED ALWAYS AS (
    CASE
      WHEN status = 'відкрита' THEN cashier_id
      ELSE NULL
    END
  ) STORED,
  UNIQUE KEY uq_one_open_shift_per_cashier (active_cashier_id),
  FOREIGN KEY (cashier_id) REFERENCES cashier (cashier_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  INDEX idx_shift_status (status, opened_at)
);

INSERT INTO
  cash_shift (
    shift_id,
    cashier_id,
    opened_at,
    closed_at,
    opening_balance,
    closing_balance,
    status
  )
VALUES
  (
    1,
    1,
    '2026-10-01 08:00:00',
    NOW(),
    0,
    486.50,
    'закрита'
  );

-- 7. Таблиця квитків (згідно з Табл. 3.1, Рис. 3.2 та вимогами 3НФ)
-- Поле departure_date_time винесене в trip.departure_datetime для усунення надлишковості
CREATE TABLE ticket (
  ticket_id INT PRIMARY KEY AUTO_INCREMENT,
  passenger_id INT NOT NULL,
  shift_id INT NOT NULL DEFAULT 1,
  seat_id INT,
  trip_id INT,
  ticket_number VARCHAR(50) NOT NULL UNIQUE,
  departure_station VARCHAR(100) NOT NULL,
  arrival_station VARCHAR(100) NOT NULL,
  fare_type VARCHAR(50) NOT NULL,
  includes_bedding BIT NOT NULL,
  services_json JSON NULL,
  final_price DECIMAL(10, 2) NOT NULL,
  purchase_date_time DATETIME NOT NULL,
  ticket_status ENUM('active', 'refunded') NOT NULL DEFAULT 'active',
  FOREIGN KEY (shift_id) REFERENCES cash_shift (shift_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  FOREIGN KEY (passenger_id) REFERENCES passenger (passenger_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  FOREIGN KEY (seat_id) REFERENCES seat (seat_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  FOREIGN KEY (trip_id) REFERENCES trip (trip_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- 8. Таблиця повернень квитків (згідно з Табл. 3.1 пояснювальної записки)
CREATE TABLE refund (
  refund_id INT PRIMARY KEY AUTO_INCREMENT,
  ticket_id INT NOT NULL,
  shift_id INT NOT NULL DEFAULT 1,
  refund_receipt_number VARCHAR(50) NOT NULL UNIQUE,
  refund_date_time DATETIME NOT NULL,
  refund_reason VARCHAR(300),
  retention_amount DECIMAL(10, 2) NOT NULL,
  commission_fee DECIMAL(10, 2) NOT NULL DEFAULT 20.00,
  refund_amount DECIMAL(10, 2) NOT NULL,
  UNIQUE KEY uq_refund_ticket (ticket_id),
  FOREIGN KEY (shift_id) REFERENCES cash_shift (shift_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  FOREIGN KEY (ticket_id) REFERENCES ticket (ticket_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- Наповнення таблиці пасажирів (6 записів з датами народження)
INSERT INTO
  passenger (
    passenger_id,
    last_name,
    first_name,
    middle_name,
    phone_number,
    email,
    document_number,
    discount_category,
    birth_date
  )
VALUES
  (
    1,
    'Бойко',
    'Марія',
    'Анатоліївна',
    '0971112233',
    'mariya.boyko@gmail.com',
    '123456789',
    'студентський',
    '2005-04-12'
  ),
  (
    2,
    'Коваленко',
    'Олександр',
    'Іванович',
    '0502223344',
    'oleksandr@ukr.net',
    '987654321',
    'повний',
    '1988-09-23'
  ),
  (
    3,
    'Сидоренко',
    'Анна',
    'Олегівна',
    '0633334455',
    'anna.syd@gmail.com',
    '456789123',
    'дитячий',
    '2016-06-15'
  ),
  (
    4,
    'Мельник',
    'Дмитро',
    'Васильович',
    '0984445566',
    'dmitry@ukr.net',
    '654321987',
    'повний',
    '1995-11-30'
  ),
  (
    5,
    'Ткаченко',
    'Олена',
    'Сергіївна',
    '0505556677',
    'olena.tk@gmail.com',
    '789123456',
    'студентський',
    '2004-02-18'
  ),
  (
    6,
    'Петренко',
    'Ірина',
    'Миколаївна',
    '0671234567',
    NULL,
    '111222333',
    'повний',
    '1991-07-08'
  );

-- Наповнення таблиці потягів (5 записів)
INSERT INTO
  train (
    train_id,
    train_number,
    route_name,
    departure_station,
    arrival_station,
    travel_time
  )
VALUES
  (
    1,
    '063О',
    'Харків-Пас. - Київ-Пас.',
    'Харків-Пас.',
    'Київ-Пас.',
    '08 год 30 хв'
  ),
  (
    2,
    '724К',
    'Харків-Пас. - Дніпро-Головний',
    'Харків-Пас.',
    'Дніпро-Головний',
    '04 год 15 хв'
  ),
  (
    3,
    '017Х',
    'Дніпро-Головний - Львів',
    'Дніпро-Головний',
    'Львів',
    '16 год 40 хв'
  ),
  (
    4,
    '105К',
    'Київ-Пас. - Одеса-Головна',
    'Київ-Пас.',
    'Одеса-Головна',
    '09 год 20 хв'
  ),
  (
    5,
    '007Ш',
    'Київ-Пас. - Львів',
    'Київ-Пас.',
    'Львів',
    '07 год 10 хв'
  );

-- Наповнення таблиці рейсів (5 записів)
INSERT INTO
  trip (
    trip_id,
    train_id,
    departure_datetime,
    arrival_datetime,
    status
  )
VALUES
  (
    1,
    1,
    '2026-11-01 08:30:00',
    '2026-11-01 17:00:00',
    'завершено'
  ),
  (
    2,
    3,
    '2026-11-02 12:00:00',
    '2026-11-03 04:40:00',
    'завершено'
  ),
  (
    3,
    4,
    '2026-11-03 18:45:00',
    '2026-11-04 04:05:00',
    'завершено'
  ),
  (
    4,
    2,
    '2026-11-05 06:10:00',
    '2026-11-05 10:25:00',
    'завершено'
  ),
  (
    5,
    1,
    '2026-11-20 10:30:00',
    '2026-11-20 19:00:00',
    'заплановано'
  );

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
VALUES
  (1, 'Харків-Пас.', 1, NULL, '08:30:00', 0, 0),
  (
    1,
    'Полтава-Київська',
    2,
    '11:00:00',
    '11:05:00',
    5,
    143
  ),
  (1, 'Київ-Пас.', 3, '17:00:00', NULL, 0, 486),
  (2, 'Харків-Пас.', 1, NULL, '06:10:00', 0, 0),
  (2, 'Дніпро-Головний', 2, '10:25:00', NULL, 0, 218),
  (3, 'Дніпро-Головний', 1, NULL, '12:00:00', 0, 0),
  (
    3,
    'Київ-Пас.',
    2,
    '20:00:00',
    '20:20:00',
    20,
    533
  ),
  (3, 'Львів', 3, '04:40:00', NULL, 0, 1024),
  (4, 'Київ-Пас.', 1, NULL, '18:45:00', 0, 0),
  (4, 'Одеса-Головна', 2, '04:05:00', NULL, 0, 475),
  (5, 'Київ-Пас.', 1, NULL, '10:30:00', 0, 0),
  (5, 'Львів', 2, '17:40:00', NULL, 0, 540);

-- Наповнення таблиці типів вагонів (5 записів)
INSERT INTO
  carriage_type (
    carriage_type_id,
    type_name,
    seats_capacity,
    bedding_cost,
    has_air_conditioning,
    has_power_outlets
  )
VALUES
  (1, 'Плацкарт', 54, 50.00, 0, 1),
  (2, 'Купе', 36, 60.00, 1, 1),
  (3, 'Люкс', 18, 80.00, 1, 1),
  (4, '1-й клас', 64, 50.00, 1, 1),
  (5, '2-й клас', 80, 50.00, 1, 0);

-- Наповнення таблиці вагонів (6 записів)
INSERT INTO
  carriage (
    carriage_id,
    train_id,
    carriage_type_id,
    carriage_number_in_train,
    factory_number,
    build_year,
    last_inspection_date,
    status
  )
VALUES
  (
    1,
    1,
    2,
    1,
    'UA-10021',
    2018,
    '2026-09-10',
    'справний'
  ),
  (
    2,
    1,
    1,
    2,
    'UA-10022',
    2015,
    '2026-08-15',
    'справний'
  ),
  (
    3,
    1,
    3,
    3,
    'UA-10023',
    2021,
    '2026-10-01',
    'справний'
  ),
  (
    4,
    2,
    2,
    1,
    'UA-20011',
    2019,
    '2026-09-20',
    'справний'
  ),
  (
    5,
    3,
    1,
    1,
    'UA-30041',
    2012,
    '2026-07-12',
    'справний'
  ),
  (
    6,
    4,
    3,
    1,
    'UA-40015',
    2022,
    '2026-10-18',
    'справний'
  );

-- Наповнення таблиці місць (16 записів з різними категоріями, розташуванням, цінами та зручностями)
INSERT INTO
  seat (
    seat_id,
    carriage_id,
    seat_number,
    seat_location,
    price,
    is_available
  )
VALUES
  -- Вагон 1 (потяг 1, Купе, кондиціонер: 1, розетка: 1)
  (1, 1, 1, 'нижнє', 500.00, 0),
  (2, 1, 2, 'верхнє', 480.00, 1),
  (3, 1, 3, 'нижнє', 500.00, 1),
  (4, 1, 4, 'верхнє', 480.00, 1),
  -- Вагон 2 (потяг 1, Плацкарт, кондиціонер: 0, розетка: 1)
  (5, 2, 1, 'нижнє', 250.00, 0),
  (6, 2, 2, 'верхнє', 230.00, 1),
  (7, 2, 3, 'нижнє', 300.00, 0),
  (8, 2, 4, 'верхнє', 230.00, 1),
  -- Вагон 3 (потяг 1, Люкс, кондиціонер: 1, розетка: 1)
  (9, 3, 1, 'нижнє', 950.00, 1),
  (10, 3, 2, 'нижнє', 950.00, 1),
  -- Вагон 4 (потяг 2, Купе, кондиціонер: 1, розетка: 1)
  (11, 4, 1, 'нижнє', 180.00, 0),
  (12, 4, 2, 'верхнє', 170.00, 1),
  -- Вагон 5 (потяг 3, Плацкарт, кондиціонер: 0, розетка: 0)
  (13, 5, 1, 'нижнє', 315.00, 0),
  (14, 5, 2, 'верхнє', 300.00, 1),
  -- Вагон 6 (потяг 4, Люкс, кондиціонер: 1, розетка: 1)
  (15, 6, 1, 'нижнє', 620.00, 0),
  (16, 6, 2, 'нижнє', 620.00, 1);

-- Наповнення таблиці квитків (6 записів)
INSERT INTO
  ticket (
    ticket_id,
    passenger_id,
    seat_id,
    trip_id,
    ticket_number,
    departure_station,
    arrival_station,
    fare_type,
    includes_bedding,
    final_price,
    purchase_date_time
  )
VALUES
  (
    1,
    1,
    5,
    1,
    'TK-1001-2026',
    'Харків-Пас.',
    'Київ-Пас.',
    'студентський',
    1,
    250.00,
    '2026-10-20 14:15:00'
  ),
  (
    2,
    2,
    1,
    1,
    'TK-1002-2026',
    'Харків-Пас.',
    'Київ-Пас.',
    'повний',
    1,
    500.00,
    '2026-10-21 10:00:00'
  ),
  (
    3,
    3,
    13,
    2,
    'TK-1003-2026',
    'Дніпро-Головний',
    'Львів',
    'дитячий',
    0,
    315.00,
    '2026-10-22 09:30:00'
  ),
  (
    4,
    4,
    15,
    3,
    'TK-1004-2026',
    'Київ-Пас.',
    'Одеса-Головна',
    'повний',
    1,
    620.00,
    '2026-10-23 16:20:00'
  ),
  (
    5,
    5,
    11,
    4,
    'TK-1005-2026',
    'Харків-Пас.',
    'Дніпро-Головний',
    'студентський',
    1,
    180.00,
    '2026-10-24 11:45:00'
  ),
  (
    6,
    1,
    7,
    5,
    'TK-1006-2026',
    'Харків-Пас.',
    'Київ-Пас.',
    'студентський',
    1,
    300.00,
    '2026-11-11 20:15:00'
  );

-- Наповнення таблиці повернень (5 записів)
INSERT INTO
  refund (
    refund_id,
    ticket_id,
    refund_receipt_number,
    refund_date_time,
    refund_reason,
    retention_amount,
    refund_amount
  )
VALUES
  (
    1,
    3,
    'RF-9001-2026',
    '2026-10-25 10:00:00',
    'Зміна планів пасажира',
    31.50,
    283.50
  ),
  (
    2,
    4,
    'RF-9002-2026',
    '2026-10-26 12:30:00',
    'Хвороба',
    62.00,
    558.00
  ),
  (
    3,
    5,
    'RF-9003-2026',
    '2026-10-27 15:10:00',
    'Помилка при виборі дати',
    18.00,
    162.00
  ),
  (
    4,
    1,
    'RF-9004-2026',
    '2026-10-28 09:00:00',
    'Скасування поїздки',
    25.00,
    225.00
  ),
  (
    5,
    2,
    'RF-9005-2026',
    '2026-10-29 17:40:00',
    'Особисті причини',
    50.00,
    450.00
  );

UPDATE ticket
SET
  ticket_status = 'refunded'
WHERE
  -- Усі квитки, для яких уже є запис про повернення.
  ticket_id IN (
    SELECT
      ticket_id
    FROM
      refund
  );

-- Це фізично придатні місця; зайнятість визначається активними квитками для конкретного рейсу.
UPDATE seat
SET
  is_available = 1;

-- Демонстрація алгоритмічної залежності з розділу 1.2 записки:
-- Розрахунок віку пасажира за датою народження та перевірка права на дитячий квиток (< 14 років)
SELECT
  CONCAT(
    last_name,
    ' ',
    first_name,
    ' ',
    COALESCE(middle_name, '')
  ) AS `пасажир`,
  birth_date AS `дата народження`,
  TIMESTAMPDIFF(YEAR, birth_date, '2026-11-01') AS `вік (років)`,
  discount_category AS `категорія`,
  CASE
    WHEN TIMESTAMPDIFF(YEAR, birth_date, '2026-11-01') < 14 THEN 'Підтверджено: має право на дитячий тариф'
    ELSE 'Дорослий / повний тариф'
  END AS `перевірка тарифу`
FROM
  passenger;

-- =========================================================================
-- РОЗДІЛ 1. СТАТИСТИЧНІ ТА АНАЛІТИЧНІ ВИБІРКИ
-- (Відповідно до Розділу 2 «ПОСТАНОВКА ЗАДАЧІ» пояснювальної записки)
-- =========================================================================
-- Завдання 1. Обсяги проданих квитків за потягами
-- Поля: номер потяга, назва маршруту, загальна кількість проданих квитків, сума залучених коштів, середня вартість одного квитка
SELECT
  tr.train_number AS `номер потяга`,
  tr.route_name AS `назва маршруту`,
  COUNT(t.ticket_id) AS `загальна кількість проданих квитків`,
  COALESCE(SUM(t.final_price), 0.00) AS `сума залучених коштів`,
  COALESCE(ROUND(AVG(t.final_price), 2), 0.00) AS `середня вартість одного квитка`
FROM
  train tr
  LEFT JOIN trip tp ON tr.train_id = tp.train_id
  LEFT JOIN ticket t ON tp.trip_id = t.trip_id
GROUP BY
  tr.train_id,
  tr.train_number,
  tr.route_name
ORDER BY
  `загальна кількість проданих квитків` DESC,
  `сума залучених коштів` DESC;

-- Завдання 2. Завантаженість типів вагонів
-- Поля: назва типу вагона, кількість реалізованих місць, кількість повернутих квитків, відсоток повернень від загальної кількості
SELECT
  ct.type_name AS `назва типу вагона`,
  COUNT(DISTINCT t.ticket_id) AS `кількість реалізованих місць`,
  COUNT(DISTINCT r.refund_id) AS `кількість повернутих квитків`,
  ROUND(
    CASE
      WHEN COUNT(DISTINCT t.ticket_id) > 0 THEN (
        COUNT(DISTINCT r.refund_id) * 100.0 / COUNT(DISTINCT t.ticket_id)
      )
      ELSE 0.00
    END,
    2
  ) AS `відсоток повернень від загальної кількості`
FROM
  carriage_type ct
  JOIN carriage c ON ct.carriage_type_id = c.carriage_type_id
  JOIN seat s ON c.carriage_id = s.carriage_id
  JOIN ticket t ON s.seat_id = t.seat_id
  LEFT JOIN refund r ON t.ticket_id = r.ticket_id
GROUP BY
  ct.carriage_type_id,
  ct.type_name
ORDER BY
  `кількість реалізованих місць` DESC;

-- Завдання 3. Рейси з найбільшим пасажиропотоком для кожного потяга.
-- Якщо кілька рейсів мають однаковий максимум, показуємо їх усі.
SELECT
  tr.train_number AS `номер потяга`,
  tp.departure_datetime AS `дата відправлення`,
  COUNT(t.ticket_id) AS `кількість проданих квитків`,
  IFNULL(SUM(t.final_price), 0.00) AS `сума виручки`
FROM
  train tr
  JOIN trip tp ON tr.train_id = tp.train_id
  LEFT JOIN ticket t ON tp.trip_id = t.trip_id
GROUP BY
  tr.train_id,
  tr.train_number,
  tp.trip_id,
  tp.departure_datetime
HAVING
  COUNT(t.ticket_id) >= ALL (
    SELECT
      COUNT(t2.ticket_id)
    FROM
      trip tp2
      LEFT JOIN ticket t2 ON tp2.trip_id = t2.trip_id
    WHERE
      tp2.train_id = tr.train_id
    GROUP BY
      tp2.trip_id
  )
ORDER BY
  `кількість проданих квитків` DESC,
  `сума виручки` DESC;

-- Завдання 4. Статистика по реалізованих документах для кожної станції призначення
-- Поля: назва станції, кількість оформлених квитків, кількість пільгових квитків, загальна сума виручки
SELECT
  t.arrival_station AS `назва станції`,
  COUNT(t.ticket_id) AS `кількість оформлених квитків`,
  SUM(
    CASE
      WHEN t.fare_type != 'повний' THEN 1
      ELSE 0
    END
  ) AS `кількість пільгових квитків`,
  SUM(t.final_price) AS `загальна сума виручки`
FROM
  ticket t
GROUP BY
  t.arrival_station
ORDER BY
  `кількість оформлених квитків` DESC,
  `загальна сума виручки` DESC;

-- =========================================================================
-- РОЗДІЛ 2. КОМПЛЕКСНІ ФІЛЬТРАЦІЇ ВІЛЬНИХ МІСЦЬ
-- (Відповідно до Розділу 2 «ПОСТАНОВКА ЗАДАЧІ» пояснювальної записки)
-- Критерії фільтрації:
--  1) Тип вагона (Плацкарт, Купе, Люкс) – carriage_type.type_name
--  2) Розташування місця (верхнє / нижнє) – seat.seat_location
--  3) Наявність додаткових зручностей (кондиціонер, розетка) – carriage_type.has_air_conditioning, carriage_type.has_power_outlets
--  4) Інтервал вартості проїзду (від – до) – seat.price
-- =========================================================================
-- 2.1. Комбінація 1 (3 критерії): тип вагона + розташування місця + інтервал вартості
-- Приклад: пошук вільних місць у вагоні 'Купе', розташування 'нижнє', ціна від 400 до 600 грн
SELECT
  s.seat_id,
  tr.train_number AS `номер потяга`,
  tr.route_name AS `маршрут`,
  c.carriage_number_in_train AS `номер вагона`,
  ct.type_name AS `тип вагона`,
  s.seat_number AS `номер місця`,
  s.seat_location AS `розташування місця`,
  ct.has_air_conditioning AS `кондиціонер`,
  ct.has_power_outlets AS `розетка`,
  s.price AS `вартість проїзду`
FROM
  seat s
  JOIN carriage c ON s.carriage_id = c.carriage_id
  JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id
  JOIN train tr ON c.train_id = tr.train_id
WHERE
  s.is_available = 1
  AND ct.type_name = 'Купе'
  AND s.seat_location = 'нижнє'
  AND s.price BETWEEN 400.00 AND 600.00;

-- 2.2. Комбінація 2 (3 критерії): тип вагона + додаткові зручності (наявність розетки) + інтервал вартості
-- Приклад: пошук вільних місць у 'Плацкарті' з наявністю розетки за ціною до 250 грн
SELECT
  s.seat_id,
  tr.train_number AS `номер потяга`,
  tr.route_name AS `маршрут`,
  c.carriage_number_in_train AS `номер вагона`,
  ct.type_name AS `тип вагона`,
  s.seat_number AS `номер місця`,
  s.seat_location AS `розташування місця`,
  ct.has_air_conditioning AS `кондиціонер`,
  ct.has_power_outlets AS `розетка`,
  s.price AS `вартість проїзду`
FROM
  seat s
  JOIN carriage c ON s.carriage_id = c.carriage_id
  JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id
  JOIN train tr ON c.train_id = tr.train_id
WHERE
  s.is_available = 1
  AND ct.type_name = 'Плацкарт'
  AND ct.has_power_outlets = 1
  AND s.price <= 250.00;

-- 2.3. Комбінація 3 (3 критерії): розташування місця + наявність кондиціонера + інтервал вартості
-- Приклад: пошук вільних нижніх місць у вагонах із кондиціонером вартістю від 300 до 1000 грн
SELECT
  s.seat_id,
  tr.train_number AS `номер потяга`,
  tr.route_name AS `маршрут`,
  c.carriage_number_in_train AS `номер вагона`,
  ct.type_name AS `тип вагона`,
  s.seat_number AS `номер місця`,
  s.seat_location AS `розташування місця`,
  ct.has_air_conditioning AS `кондиціонер`,
  ct.has_power_outlets AS `розетка`,
  s.price AS `вартість проїзду`
FROM
  seat s
  JOIN carriage c ON s.carriage_id = c.carriage_id
  JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id
  JOIN train tr ON c.train_id = tr.train_id
WHERE
  s.is_available = 1
  AND s.seat_location = 'нижнє'
  AND ct.has_air_conditioning = 1
  AND s.price BETWEEN 300.00 AND 1000.00;

-- 2.4. Комплексний пошук за всіма 4 критеріями одночасно:
-- Тип вагона ('Купе' або 'Плацкарт') + розташування ('верхнє') + зручності (кондиціонер + розетка) + інтервал вартості (від 150 до 500 грн)
SELECT
  s.seat_id,
  tr.train_number AS `номер потяга`,
  tr.route_name AS `маршрут`,
  c.carriage_number_in_train AS `номер вагона`,
  ct.type_name AS `тип вагона`,
  s.seat_number AS `номер місця`,
  s.seat_location AS `розташування місця`,
  ct.has_air_conditioning AS `кондиціонер`,
  ct.has_power_outlets AS `розетка`,
  s.price AS `вартість проїзду`
FROM
  seat s
  JOIN carriage c ON s.carriage_id = c.carriage_id
  JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id
  JOIN train tr ON c.train_id = tr.train_id
WHERE
  s.is_available = 1
  AND ct.type_name IN ('Купе', 'Плацкарт')
  AND s.seat_location = 'верхнє'
  AND ct.has_air_conditioning = 1
  AND ct.has_power_outlets = 1
  AND s.price BETWEEN 150.00 AND 500.00;
