const database = require("../db/connection");
const runDBCommand = database.runDBCommand;
const withTransaction = database.withTransaction;

const servicePrices = { coffee: 35, tea: 20, luggage: 45, pet: 150 };
const fareCoefficients = { повний: 1, дитячий: 0.75, студентський: 0.5 };
const carriageCoefficients = {
  Плацкарт: 1,
  Купе: 1.35,
  Люкс: 2.2,
  "1-й клас": 1.8,
  "2-й клас": 1.25,
};
function safeJson(value) {
  return JSON.stringify(value)
    .replace(/</g, "\\u003c")
    .replace(/\u2028/g, "\\u2028")
    .replace(/\u2029/g, "\\u2029");
}

function dayCoefficient(date) {
  const day = new Date(`${date}T12:00:00`).getDay();
  if (day === 2 || day === 3) return 0.9;
  if (day === 5 || day === 0) return 1.1;
  return 1;
}

function ageAt(birthDate, onDate) {
  const birth = new Date(`${birthDate}T00:00:00`);
  const target = new Date(`${onDate}T00:00:00`);
  let age = target.getFullYear() - birth.getFullYear();
  if (
    target.getMonth() < birth.getMonth() ||
    (target.getMonth() === birth.getMonth() &&
      target.getDate() < birth.getDate())
  )
    age--;
  return age;
}

function calculateServicesTotal(services, beddingCost) {
  const serviceNames = Object.keys(servicePrices);
  const parsedBeddingCost = Number(beddingCost);
  const effectiveBeddingCost = Number.isFinite(parsedBeddingCost) && parsedBeddingCost > 0
    ? parsedBeddingCost
    : 50;
  let total = services.bedding ? effectiveBeddingCost : 0;
  for (let i = 0; i < serviceNames.length; i++) {
    const name = serviceNames[i];
    if (services[name]) total += servicePrices[name];
  }
  return total;
}

async function bookingData(cashierId) {
  const bookingResults = await Promise.all([
    // заплановані рейси
    runDBCommand(`SELECT tp.trip_id, tp.train_id, tr.train_number, tr.route_name,
            tr.departure_station, tr.arrival_station, tr.travel_time,
            DATE_FORMAT(tp.departure_datetime, '%Y-%m-%d %H:%i:%s') AS departure_datetime,
            DATE_FORMAT(tp.arrival_datetime, '%Y-%m-%d %H:%i:%s') AS arrival_datetime,
            DATE_FORMAT(tp.departure_datetime, '%Y-%m-%d') AS dep_date_raw,
            DATE_FORMAT(tp.departure_datetime, '%d.%m.%Y') AS dep_date,
            DATE_FORMAT(tp.departure_datetime, '%H:%i') AS dep_time,
            DATE_FORMAT(tp.arrival_datetime, '%d.%m.%Y %H:%i') AS arrival_display,
            DATE_FORMAT(tp.arrival_datetime, '%d.%m.%Y') AS arr_date,
            DATE_FORMAT(tp.arrival_datetime, '%H:%i') AS arr_time,
            TIMESTAMPDIFF(MINUTE,tp.departure_datetime,tp.arrival_datetime) AS duration_minutes,
            tc.category_name,tc.average_speed,
            (SELECT MIN(s0.price) FROM seat s0 JOIN carriage c0 ON c0.carriage_id=s0.carriage_id WHERE c0.train_id=tr.train_id) AS min_price
          FROM trip tp JOIN train tr ON tr.train_id=tp.train_id
          JOIN train_category tc ON tc.category_id=tr.category_id
          WHERE tp.status='заплановано' AND tp.departure_datetime >= NOW()
          ORDER BY tp.departure_datetime`),
    // справні вагони
    runDBCommand(`SELECT c.carriage_id, c.train_id, c.carriage_number_in_train,
            ct.type_name AS carriage_type, ct.seats_capacity, ct.bedding_cost,
            ct.has_air_conditioning, ct.has_power_outlets
          FROM carriage c JOIN carriage_type ct ON ct.carriage_type_id=c.carriage_type_id
          WHERE c.status='справний' ORDER BY c.train_id,c.carriage_number_in_train`),
    // доступні місця у справних вагонах
    runDBCommand(`SELECT s.seat_id,s.carriage_id,c.train_id,ct.type_name AS carriage_type,s.seat_number,s.seat_location,
            s.seat_type,s.floor_number,s.is_accessible_for_disabled,s.price
          FROM seat s JOIN carriage c ON c.carriage_id=s.carriage_id
          JOIN carriage_type ct ON ct.carriage_type_id=c.carriage_type_id
          WHERE s.is_available=1
          ORDER BY c.train_id,c.carriage_number_in_train,s.seat_number`),
    // активні квитки потрібні, щоб знати, які місця вже зайняті на рейсах
    runDBCommand("SELECT seat_id,trip_id FROM ticket WHERE ticket_status='active'"),
    // зупинки маршрутів
    runDBCommand(
      "SELECT train_id,station_name,stop_order,DATE_FORMAT(arrival_time,'%H:%i') AS arr_time,DATE_FORMAT(departure_time,'%H:%i') AS dep_time,stop_duration_minutes AS stop_duration,distance_from_start_km AS distance_from_start FROM route_station ORDER BY train_id,stop_order",
    ),
    // список усіх станцій
    runDBCommand(`SELECT station_name FROM (
            SELECT departure_station AS station_name FROM train UNION SELECT arrival_station FROM train
            UNION SELECT station_name FROM route_station
          ) s ORDER BY station_name`),
  ]);
  const trips = bookingResults[0];
  const carriages = bookingResults[1];
  const seats = bookingResults[2];
  const activeTickets = bookingResults[3];
  const routeStations = bookingResults[4];
  const stations = bookingResults[5];

  const bookedTripsBySeat = {};
  for (let i = 0; i < activeTickets.length; i++) {
    const ticket = activeTickets[i];
    if (!bookedTripsBySeat[ticket.seat_id]) {
      bookedTripsBySeat[ticket.seat_id] = [];
    }
    bookedTripsBySeat[ticket.seat_id].push(ticket.trip_id);
  }

  for (let i = 0; i < seats.length; i++) {
    const bookedTrips = bookedTripsBySeat[seats[i].seat_id] || [];
    seats[i].booked_trip_ids = bookedTrips.join(",");
  }
  const activeShiftRows = await runDBCommand(
    `SELECT cs.shift_id,c.cashier_id,c.last_name,c.first_name,c.role
      FROM cash_shift cs JOIN cashier c ON c.cashier_id=cs.cashier_id
      WHERE cs.status='відкрита' AND cs.cashier_id=? ORDER BY cs.opened_at DESC LIMIT 1`,
    [cashierId],
  );
  let activeShift = null;
  if (activeShiftRows.length > 0) {
    activeShift = activeShiftRows[0];
  }
  const popularStations = [];
  for (let i = 0; i < stations.length; i++) {
    popularStations.push(stations[i].station_name);
  }
  return {
    trips,
    carriages,
    seats,
    routeStations,
    passengers: [],
    popularStations,
    activeShift,
  };
}

exports.home = async function (req, res) {
  try {
    const data = await bookingData(req.user.cashier_id);
    res.render("booking", {
      trips: data.trips,
      carriages: data.carriages,
      seats: data.seats,
      routeStations: data.routeStations,
      passengers: data.passengers,
      popularStations: data.popularStations,
      activeShift: data.activeShift,
      currentUser: req.user,
      safeJson: safeJson,
      searchQuery: req.query,
      message: req.query.message || "",
      error: req.query.error || "",
      justBoughtTicket: null,
    });
  } catch (error) {
    console.error(error);
    res
      .status(500)
      .send(
        "Не вдалося завантажити пошук рейсів. Перевірте підключення до бази даних.",
      );
  }
};

exports.searchTrips = async function (req, res) {
  try {
    const from = String(req.query.from || "").trim();
    const to = String(req.query.to || "").trim();
    const date = String(req.query.date || "").trim();
    const trips = await runDBCommand(
      `SELECT tp.trip_id,tp.train_id,tr.train_number,tr.route_name,
            tr.departure_station,tr.arrival_station,tr.travel_time,
            DATE_FORMAT(tp.departure_datetime,'%Y-%m-%d %H:%i:%s') AS departure_datetime,
            DATE_FORMAT(tp.arrival_datetime,'%Y-%m-%d %H:%i:%s') AS arrival_datetime,
            DATE_FORMAT(tp.departure_datetime,'%Y-%m-%d') AS dep_date_raw,
            DATE_FORMAT(tp.departure_datetime,'%d.%m.%Y') AS dep_date,
            DATE_FORMAT(tp.departure_datetime,'%H:%i') AS dep_time,
            DATE_FORMAT(tp.arrival_datetime,'%d.%m.%Y %H:%i') AS arrival_display,
            DATE_FORMAT(tp.arrival_datetime,'%d.%m.%Y') AS arr_date,
            DATE_FORMAT(tp.arrival_datetime,'%H:%i') AS arr_time,
            TIMESTAMPDIFF(MINUTE,tp.departure_datetime,tp.arrival_datetime) AS duration_minutes,
            tc.category_name,tc.average_speed,
            (SELECT MIN(s0.price) FROM seat s0 JOIN carriage c0 ON c0.carriage_id=s0.carriage_id WHERE c0.train_id=tr.train_id) AS min_price
          FROM trip tp JOIN train tr ON tr.train_id=tp.train_id
          JOIN train_category tc ON tc.category_id=tr.category_id
          WHERE tp.status='заплановано' AND tp.departure_datetime >= NOW()
            AND (?='' OR DATE(tp.departure_datetime)=?)
            AND (?='' OR EXISTS (SELECT 1 FROM route_station rs WHERE rs.train_id=tr.train_id AND rs.station_name LIKE CONCAT('%',?,'%')) OR tr.departure_station LIKE CONCAT('%',?,'%'))
            AND (?='' OR EXISTS (SELECT 1 FROM route_station rs WHERE rs.train_id=tr.train_id AND rs.station_name LIKE CONCAT('%',?,'%')) OR tr.arrival_station LIKE CONCAT('%',?,'%'))
          ORDER BY tp.departure_datetime`,
      [date, date, from, from, from, to, to, to],
    );
    res.json({ success: true, trips });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: "Помилка пошуку рейсів" });
  }
};

exports.searchPassengers = async function (req, res) {
  const query = String(req.query.q || "").trim();
  if (query.length < 2)
    return res
      .status(400)
      .json({
        success: false,
        message: "Введіть щонайменше 2 символи для пошуку.",
      });
  try {
    const passengers = await runDBCommand(
      `SELECT passenger_id,last_name,first_name,middle_name,phone_number,email,document_number,
            discount_category,DATE_FORMAT(birth_date,'%Y-%m-%d') AS birth_date
            FROM passenger WHERE document_number LIKE CONCAT('%',?,'%') 
            OR last_name LIKE CONCAT('%',?,'%')
            OR first_name LIKE CONCAT('%',?,'%') ORDER BY last_name,first_name LIMIT 12`,
      [query, query, query],
    );
    res.json({ success: true, passengers });
  } 
  catch (e) {
    console.error(e);
    res
      .status(500)
      .json({ success: false, message: "Не вдалося знайти пасажира." });
  }
};

exports.calculatePrice = async function (req, res) {
  try {
    const seatId = Number(req.body.seat_id);
    const tripId = Number(req.body.trip_id);
    if (!seatId || !tripId)
      return res
        .status(400)
        .json({ success: false, message: "Оберіть рейс і місце." });
    const rows = await runDBCommand(
      `SELECT s.price,ct.type_name,ct.bedding_cost,tp.departure_datetime
            FROM seat s JOIN carriage c ON c.carriage_id=s.carriage_id
            JOIN carriage_type ct ON ct.carriage_type_id=c.carriage_type_id
            JOIN trip tp ON tp.trip_id=? AND tp.train_id=c.train_id WHERE s.seat_id=?`,
      [tripId, seatId],
    );
    const seat = rows[0];
    if (!seat)
      return res
        .status(404)
        .json({ success: false, message: "Місце не належить обраному рейсу." });
    let fare = "повний";
    if (fareCoefficients[req.body.fare_type]) {
      fare = req.body.fare_type;
    }
    const date = seat.departure_datetime.slice(0, 10);
    const basePrice = Number(seat.price);
    const wagonCoeff = carriageCoefficients[seat.type_name] || 1;
    const services = req.body.services || req.body;
    const servicesTotal = calculateServicesTotal(services, seat.bedding_cost);
    const finalPrice =
      Math.round(
        (basePrice *
          dayCoefficient(date) *
          wagonCoeff *
          fareCoefficients[fare] +
          servicesTotal) *
          100,
      ) / 100;
    res.json({
      success: true,
      calculation: {
        basePrice: Number(basePrice.toFixed(2)),
        dayCoeff: dayCoefficient(date),
        wagonCoeff,
        fareCoeff: fareCoefficients[fare],
        servicesTotal: Number(servicesTotal.toFixed(2)),
        finalPrice,
      },
    });
  } catch (error) {
    console.error(error);
    res
      .status(500)
      .json({ success: false, message: "Не вдалося розрахувати вартість." });
  }
};

exports.purchase = async function (req, res) {
  try {
    // Отримання даних
    const body = req.body;
    const tripId = Number(body.trip_id);
    const seatId = Number(body.seat_id);
    if (!tripId || !seatId || !body.departure_station || !body.arrival_station)
      throw new Error("Оберіть рейс, станцію посадки, висадки та місце.");
    let fare = "повний";
    if (fareCoefficients[body.fare_type]) {
      fare = body.fare_type;
    }
    const services = {
      bedding:
        body.bedding === "on" ||
        body.includes_bedding === "on" ||
        body.bedding === "true",
      coffee:
        body.coffee === "on" ||
        body.includes_coffee === "on" ||
        body.coffee === "true",
      tea:
        body.tea === "on" || body.includes_tea === "on" || body.tea === "true",
      luggage:
        body.luggage === "on" ||
        body.includes_luggage === "on" ||
        body.luggage === "true",
      pet:
        body.pet === "on" || body.includes_pet === "on" || body.pet === "true",
    };
    // початок транзакції
    const purchasedId = await withTransaction(async function (connection) {
      const cashierResult = await connection.execute(
        "SELECT cashier_id FROM cashier WHERE cashier_id=? AND is_active=1 FOR UPDATE",
        [req.user.cashier_id],
      );
      // Перевірка касира та касової зміни
      const cashiers = cashierResult[0];
      if (!cashiers.length)
        throw new Error("Єдиний касир недоступний. Перевірте таблицю cashier.");
      const shiftResult = await connection.execute(
        `SELECT shift_id FROM cash_shift WHERE status='відкрита' AND cashier_id=? ORDER BY opened_at DESC LIMIT 1 FOR UPDATE`,
        [req.user.cashier_id],
      );
      const shiftRows = shiftResult[0];
      if (!shiftRows.length)
        throw new Error("Спочатку відкрийте касову зміну.");
      const shiftId = shiftRows[0].shift_id;
      // Перевірка рейсу та місця
      const tripResult = await connection.execute(
        `SELECT tp.trip_id,tp.train_id,tp.departure_datetime,tp.status,tr.departure_station AS origin,tr.arrival_station AS destination
                FROM trip tp JOIN train tr ON tr.train_id=tp.train_id WHERE tp.trip_id=? AND tp.departure_datetime>NOW() FOR UPDATE`,
        [tripId],
      );
      const tripRows = tripResult[0];
      const trip = tripRows[0];
      if (!trip || trip.status !== "заплановано")
        throw new Error("Обраний рейс недоступний для продажу.");
      const seatResult = await connection.execute(
        `SELECT s.seat_id,s.price,c.train_id,ct.type_name,ct.bedding_cost
                FROM seat s JOIN carriage c ON c.carriage_id=s.carriage_id JOIN carriage_type ct ON ct.carriage_type_id=c.carriage_type_id
                WHERE s.seat_id=? AND c.train_id=? AND s.is_available=1 FOR UPDATE`,
        [seatId, trip.train_id],
      );
      const seatRows = seatResult[0];
      const seat = seatRows[0];
      if (!seat) throw new Error("Місце не належить обраному рейсу.");
      const takenResult = await connection.execute(
        `SELECT ticket_id FROM ticket WHERE trip_id=? AND seat_id=? AND ticket_status='active' LIMIT 1`,
        [tripId, seatId],
      );
      const taken = takenResult[0];
      if (taken.length)
        throw new Error(
          "Це місце щойно придбав інший користувач. Оновіть список місць.",
        );
      const routeResult = await connection.execute(
        `SELECT station_name,stop_order FROM route_station WHERE train_id=? ORDER BY stop_order`,
        [trip.train_id],
      );
      const route = routeResult[0];
      const stations = [];
      for (let i = 0; i < route.length; i++) {
        stations.push(route[i].station_name.toLocaleLowerCase("uk-UA"));
      }
      const departureName = String(body.departure_station).toLocaleLowerCase(
        "uk-UA",
      );
      const arrivalName = String(body.arrival_station).toLocaleLowerCase(
        "uk-UA",
      );
      // Перевірка маршруту
      const depIdx = stations.indexOf(departureName);
      const arrIdx = stations.indexOf(arrivalName);
      if (depIdx < 0 || arrIdx <= depIdx)
        throw new Error("Станції не відповідають послідовності маршруту.");

      // Робота з пасажиром
      let passengerId = Number(body.existing_passenger_id);
      if (!passengerId) {
        passengerId = null;
      }
      if (passengerId) {
        const existingResult = await connection.execute(
          "SELECT passenger_id,birth_date,discount_category FROM passenger WHERE passenger_id=? FOR UPDATE",
          [passengerId],
        );
        const existing = existingResult[0];
        if (!existing.length) throw new Error("Обраного пасажира не знайдено.");
      } else {
        const fields = [
          "passenger_last_name",
          "passenger_first_name",
          "passenger_phone",
          "passenger_document",
          "passenger_birth_date",
        ];
        let missingPassengerField = false;
        for (let i = 0; i < fields.length; i++) {
          if (!String(body[fields[i]] || "").trim())
            missingPassengerField = true;
        }
        if (missingPassengerField)
          throw new Error(
            "Заповніть ПІБ, телефон, документ і дату народження пасажира.",
          );
        const existingResult = await connection.execute(
          "SELECT passenger_id,birth_date,discount_category FROM passenger WHERE document_number=? FOR UPDATE",
          [String(body.passenger_document).trim()],
        );
        const existing = existingResult[0];
        if (existing.length) passengerId = existing[0].passenger_id;
        else {
          const passengerInsertResult = await connection.execute(
            `INSERT INTO passenger(last_name,first_name,middle_name,phone_number,email,document_number,discount_category,birth_date)
                        VALUES(?,?,?,?,?,?,?,?)`,
            [
              String(body.passenger_last_name).trim(),
              String(body.passenger_first_name).trim(),
              String(body.passenger_middle_name || "").trim() || null,
              String(body.passenger_phone).trim(),
              String(body.passenger_email || "").trim() || null,
              String(body.passenger_document).trim(),
              fare,
              String(body.passenger_birth_date),
            ],
          );
          const inserted = passengerInsertResult[0];
          passengerId = inserted.insertId;
        }
      }
      const passengerResult = await connection.execute(
        "SELECT birth_date,discount_category FROM passenger WHERE passenger_id=?",
        [passengerId],
      );
      // Перевірка тарифу
      const passengerRows = passengerResult[0];
      const passenger = passengerRows[0];
      if (
        fare === "дитячий" &&
        ageAt(passenger.birth_date, trip.departure_datetime.slice(0, 10)) >= 14
      )
        throw new Error(
          "Дитячий тариф доступний лише пасажирам молодше 14 років на дату поїздки.",
        );
      if (
        fare === "студентський" &&
        String(passenger.discount_category).toLowerCase().indexOf("студент") ===
          -1
      )
        throw new Error(
          "Студентський тариф доступний лише для пасажира зі студентською пільгою.",
        );

      // Розрахунок кінцевої вартості
      const base =
        Number(seat.price) *
        dayCoefficient(trip.departure_datetime.slice(0, 10)) *
        (carriageCoefficients[seat.type_name] || 1);
      const servicesTotal = calculateServicesTotal(services, seat.bedding_cost);
      const price = Number(
        (base * fareCoefficients[fare] + servicesTotal).toFixed(2),
      );
      const number = `TK-${Date.now()}-${Math.floor(Math.random() * 900 + 100)}`;
      // Створення квитка
      const ticketInsertResult = await connection.execute(
        `INSERT INTO ticket(passenger_id,shift_id,seat_id,trip_id,ticket_number,departure_station,arrival_station,fare_type,includes_bedding,services_json,final_price,purchase_date_time)
                VALUES(?,?,?,?,?,?,?,?,?,?,?,NOW())`,
        [
          passengerId,
          shiftId,
          seatId,
          tripId,
          number,
          String(body.departure_station).trim(),
          String(body.arrival_station).trim(),
          fare,
          services.bedding ? 1 : 0,
          JSON.stringify(services),
          price,
        ],
      );
      const inserted = ticketInsertResult[0];
      return inserted.insertId;
    });
    // Перехід до друку
    res.redirect(`/ticket/print/${purchasedId}`);
  } catch (error) {
    console.error(error);
    res
      .status(400)
      .send(
        `<h2>Не вдалося оформити квиток</h2><p>${String(error.message).replace(/[<>]/g, "")}</p><a href="/">Повернутися до пошуку</a>`,
      );
  }
};
