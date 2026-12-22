CREATE TABLE train_category (
  category_id INT PRIMARY KEY AUTO_INCREMENT,
  category_name VARCHAR(80) NOT NULL UNIQUE,
  average_speed DECIMAL(6, 2) NOT NULL DEFAULT 80,
  service_description VARCHAR(300)
);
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

INSERT INTO train_category (category_id, category_name, average_speed, service_description) VALUES
(1, 'Інтерсіті+', 160, 'Сидячі вагони 1 і 2 класу, кондиціонер, розетки'),
(2, 'Нічний швидкий', 90, 'Плацкарт і купе, постільна білизна'),
(3, 'Приміський', 60, NULL);

INSERT INTO train (train_id, category_id, train_number, route_name, departure_station, arrival_station, travel_time) VALUES
(1, 1, '731К', 'Дніпро-Головний — Київ-Пасажирський', 'Дніпро-Головний', 'Київ-Пасажирський', '5 год 59 хв'),
(2, 2, '105К', 'Київ-Пасажирський — Одеса-Головна', 'Київ-Пасажирський', 'Одеса-Головна', NULL),
(3, 2, '17К', 'Харків-Пасажирський — Ужгород', 'Харків-Пасажирський', 'Ужгород', NULL),
(4, 2, '114Л', 'Ужгород — Харків-Пасажирський', 'Ужгород', 'Харків-Пасажирський', NULL),
(5, 2, '43Ш', 'Черкаси — Івано-Франківськ', 'Черкаси', 'Івано-Франківськ', NULL);

INSERT INTO route_station (route_station_id, train_id, station_name, stop_order, arrival_time, departure_time, stop_duration_minutes, distance_from_start_km) VALUES
(1, 1, 'Дніпро-Головний', 1, '16:20:00', '16:20:00', 0, 0),
(2, 1, 'Кам''янське-Пасажирське', 2, '16:45:00', '16:46:00', 1, 34),
(3, 1, 'П''ятихатки', 3, '17:33:00', '17:34:00', 1, 128),
(4, 1, 'Олександрія', 4, '18:20:00', '18:21:00', 1, 256),
(5, 1, 'Знам''янка-Пасажирська', 5, '18:54:00', '18:55:00', 1, 296),
(6, 1, 'Ім. Тараса Шевченка', 6, '19:59:00', '20:00:00', 1, 420),
(7, 1, 'Київ-Пасажирський', 7, '22:19:00', '22:19:00', 0, 481);


-- ===== 4.4.1 Створення таблиці з вказівкою обмежень на дані стовпців. =====
CREATE TABLE carriage_type (
  carriage_type_id INT PRIMARY KEY AUTO_INCREMENT,
  type_name VARCHAR(30) NOT NULL UNIQUE,
  seats_capacity INT NOT NULL CHECK (seats_capacity > 0),
  bedding_cost DECIMAL(6, 2) NOT NULL DEFAULT 0 CHECK (bedding_cost >= 0),
  has_air_conditioning BOOLEAN NOT NULL DEFAULT 0,
  has_power_outlets BOOLEAN NOT NULL DEFAULT 0
);

INSERT INTO carriage_type (carriage_type_id, type_name, seats_capacity, bedding_cost,
                           has_air_conditioning, has_power_outlets) VALUES
(1, 'Плацкарт', 54, 95.00, 1, 1),
(2, 'Купе', 36, 95.00, 1, 1),
(3, 'Люкс', 18, 120.00, 1, 1),
(4, 'Сидячий 2 клас', 76, 0.00, 1, 1);

SELECT * FROM carriage_type;


-- ===== 4.4.2 Створення таблиці з підтримкою посилальної цілісності та зазначеної стратегії підтримки посилальної цілісності. =====
CREATE TABLE carriage (
  carriage_id INT PRIMARY KEY AUTO_INCREMENT,
  train_id INT NOT NULL,
  carriage_type_id INT NOT NULL,
  carriage_number_in_train INT NOT NULL CHECK (carriage_number_in_train > 0),
  factory_number VARCHAR(20),
  build_year INT CHECK (build_year >= 1950),
  last_inspection_date DATE,
  status VARCHAR(30) NOT NULL DEFAULT 'в експлуатації',
  UNIQUE KEY uq_carriage_number (train_id, carriage_number_in_train),
  FOREIGN KEY (train_id) REFERENCES train (train_id)
    ON DELETE CASCADE ON UPDATE RESTRICT,
  FOREIGN KEY (carriage_type_id) REFERENCES carriage_type (carriage_type_id)
    ON DELETE RESTRICT ON UPDATE RESTRICT
);

INSERT INTO carriage (carriage_id, train_id, carriage_type_id, carriage_number_in_train,
                      factory_number, build_year, last_inspection_date, status) VALUES
(1, 2, 1, 1, 'ЗН-10001', 1988, '2025-09-15', 'в експлуатації'),
(2, 2, 2, 2, 'ЗН-10002', 2005, '2026-03-10', 'в експлуатації'),
(3, 3, 1, 1, 'ЗН-20001', 1992, '2026-01-20', 'на ремонті'),
(4, 3, 2, 2, 'ЗН-20002', 2012, '2026-05-05', 'в експлуатації'),
(5, 4, 1, 1, 'ЗН-30001', 1990, '2026-02-11', 'в експлуатації'),
(6, 1, 4, 1, 'ЗН-40001', 2019, '2026-08-01', 'в експлуатації'),
(7, 1, 4, 2, 'ЗН-40002', 2019, '2026-08-01', 'в експлуатації'),
(8, 1, 4, 3, 'ЗН-40003', 2021, '2026-08-02', 'в експлуатації');

SELECT * FROM carriage;


-- ===== 4.4.3 Створення таблиці на підставі результатів запиту. =====
CREATE TABLE carriage_statistic AS
SELECT tr.train_number, ct.type_name,
       COUNT(c.carriage_id) AS carriages_count,
       SUM(ct.seats_capacity) AS seats_total
FROM train tr
INNER JOIN carriage c ON tr.train_id = c.train_id
INNER JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id
GROUP BY tr.train_number, ct.type_name;

SELECT * FROM carriage_statistic;


-- ===== 4.4.4 Зміна структури таблиці з демонстрацією роботи з транзакціями: додавання / видалення стовпців. =====
SELECT * FROM train_category;

ALTER TABLE train_category
  ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT 1;

SELECT * FROM train_category;

-- відміна змін
ALTER TABLE train_category
  DROP COLUMN is_active;

SELECT * FROM train_category;


-- ===== 4.4.5 Зміна структури таблиці: додавання / зміна / видалення обмежень та демонстрація працездатності цих обмежень. =====
ALTER TABLE route_station
  ADD CONSTRAINT CK_route_station_stop_duration
  CHECK (stop_duration_minutes BETWEEN 0 AND 60);

-- коректні дані (з наступним відкатом)
START TRANSACTION;
INSERT INTO route_station (route_station_id, train_id, station_name, stop_order,
                           arrival_time, departure_time, stop_duration_minutes,
                           distance_from_start_km)
VALUES (9, 4, 'Ужгород', 1, '22:24:00', '22:24:00', 0, 0);
SELECT * FROM route_station WHERE route_station_id = 9;
ROLLBACK;

-- некоректні дані: стоянка 90 хвилин
INSERT INTO route_station (route_station_id, train_id, station_name, stop_order,
                           arrival_time, departure_time, stop_duration_minutes,
                           distance_from_start_km)
VALUES (9, 4, 'Мукачево', 2, '07:00:00', '08:30:00', 90, 0);


-- ===== 4.4.6 Створення представлення та вибірка даних з нього. =====
CREATE VIEW v_carriage_info (train_number, route_name, carriage_number_in_train,
                             type_name, seats_capacity, status) AS
SELECT tr.train_number, tr.route_name, c.carriage_number_in_train,
       ct.type_name, ct.seats_capacity, c.status
FROM carriage c
INNER JOIN train tr ON c.train_id = tr.train_id
INNER JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id;

-- з використанням представлення
SELECT * FROM v_carriage_info
WHERE seats_capacity > 40;

-- без представлення
SELECT tr.train_number, tr.route_name, c.carriage_number_in_train,
       ct.type_name, ct.seats_capacity, c.status
FROM carriage c
INNER JOIN train tr ON c.train_id = tr.train_id
INNER JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id
WHERE ct.seats_capacity > 40;


-- ===== 4.4.7 Створення представлення з наявністю агрегатних функцій та робота з ним. =====
CREATE VIEW v_train_stat AS
SELECT tr.train_id, tr.train_number,
       COUNT(c.carriage_id) AS carriages_count,
       COUNT(DISTINCT c.carriage_type_id) AS types_count,
       SUM(ct.seats_capacity) AS total_seats
FROM train tr
INNER JOIN carriage c ON tr.train_id = c.train_id
INNER JOIN carriage_type ct ON c.carriage_type_id = ct.carriage_type_id
GROUP BY tr.train_id, tr.train_number;

SELECT * FROM v_train_stat;

SELECT * FROM v_train_stat
WHERE total_seats = (SELECT MAX(total_seats) FROM v_train_stat);


-- ===== 4.4.8 Додавання повної інформації до таблиці без зміни кількості та порядку стовпців. =====
INSERT INTO route_station VALUES
(8, 2, 'Київ-Пасажирський', 1, '22:10:00', '22:10:00', 0, 0);

SELECT * FROM route_station;


-- ===== 4.4.9 Додавання часткової інформації до таблиці зі зміною порядку стовпців. =====
INSERT INTO train_category (category_name, category_id, average_speed)
VALUES ('Регіональний експрес', 4, 110);

SELECT * FROM train_category;


-- ===== 4.4.10 Додавання даних на підставі запиту. =====
INSERT INTO carriage (carriage_id, train_id, carriage_type_id, carriage_number_in_train,
                      factory_number, build_year, last_inspection_date, status)
SELECT MAX(carriage_id) + 1, 1,
       (SELECT carriage_type_id FROM carriage WHERE carriage_id = 6),
       4, 'ЗН-40004', 2021, '2026-08-01', 'в експлуатації'
FROM carriage;

SELECT * FROM carriage;


-- ===== 4.4.11 Редагування (зміна) даних в таблиці без умови. =====
START TRANSACTION;
UPDATE carriage_type
SET bedding_cost = ROUND(bedding_cost * 1.10, 2);
SELECT * FROM carriage_type;
ROLLBACK;

SELECT * FROM carriage_type;


-- ===== 4.4.12 Редагування (зміна) даних декількох стовпців за наявності обмежень на дані цієї ж таблиці. =====
START TRANSACTION;
UPDATE carriage
SET status = 'потребує огляду',
    last_inspection_date = '2026-12-08'
WHERE build_year < 1995 AND status = 'в експлуатації';

SELECT carriage_id, factory_number, build_year, last_inspection_date, status
FROM carriage;
ROLLBACK;

SELECT carriage_id, factory_number, build_year, last_inspection_date, status
FROM carriage;


-- ===== 4.4.13 Редагування (зміна) даних декількох стовпців за наявності обмежень на дані, які зберігаються в іншій(-их) таблиці(-ях). =====
START TRANSACTION;
UPDATE carriage
SET status = 'планове ТО',
    last_inspection_date = '2026-12-08'
WHERE train_id IN (SELECT tr.train_id
                   FROM train tr
                   INNER JOIN train_category tc ON tr.category_id = tc.category_id
                   WHERE tc.category_name = 'Нічний швидкий');

SELECT carriage_id, train_id, factory_number, last_inspection_date, status
FROM carriage;
ROLLBACK;

SELECT carriage_id, train_id, factory_number, last_inspection_date, status
FROM carriage;


-- ===== 4.4.14 Видалення даних з таблиці без умови. =====
START TRANSACTION;
SELECT * FROM route_station;
DELETE FROM route_station;
SELECT * FROM route_station;
ROLLBACK;

SELECT * FROM route_station;

INSERT INTO route_station VALUES
(8, 2, 'Київ-Пасажирський', 1, '22:10:00', '22:10:00', 0, 0);

INSERT INTO train_category (category_name, category_id, average_speed)
VALUES ('Регіональний експрес', 4, 110);

-- ===== 4.4.15 Видалення даних з таблиці за наявності обмежень на дані цієї ж таблиці. =====
START TRANSACTION;
SELECT * FROM route_station;

DELETE FROM route_station
WHERE stop_duration_minutes = 0;

SELECT * FROM route_station;
ROLLBACK;


-- ===== 4.4.16 Видалення даних з таблиці за наявності обмежень на дані, які зберігаються в іншій(-их) таблиці(-ях). =====
START TRANSACTION;
SELECT DISTINCT category_id FROM train;
SELECT category_id, category_name, average_speed FROM train_category;

DELETE FROM train_category
WHERE category_id NOT IN (SELECT category_id FROM train);

SELECT category_id, category_name, average_speed FROM train_category;
ROLLBACK;