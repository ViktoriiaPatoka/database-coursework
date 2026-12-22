// створення вебсерверів на джс
const express = require("express");
// читання даних з хтмл-форми
const bodyParser = require("body-parser");

// Імпорт маршрутів проекту (MVC: Routes)
const bookingRoutes = require("./routes/booking");
const passengerRoutes = require("./routes/passenger");
const ticketRoutes = require("./routes/ticket");
const refundRoutes = require("./routes/refund");
const statRoutes = require("./routes/stat");
const shiftRoutes = require("./routes/shifts");
const adminRoutes = require("./routes/admin");
const database = require("./db/connection");
const runDBCommand = database.runDBCommand;

let app = express();

// Налаштування шаблонізатора EJS (MVC: Views)
app.set("view engine", "ejs");

// Проміжне ПЗ (middleware) для зчитування JSON та даних з форм
app.use(express.json());
app.use(bodyParser.urlencoded({ extended: false }));

app.get("/health/db", async function (req, res) {
  try {
    await runDBCommand("SELECT 1 AS connected");
    const tables = await runDBCommand("SHOW TABLES");
    const names = [];
    for (let i = 0; i < tables.length; i++) {
      const tableColumns = Object.keys(tables[i]);
      names.push(tables[i][tableColumns[0]]);
    }
    const required = [
      "train",
      "trip",
      "route_station",
      "carriage",
      "carriage_type",
      "seat",
      "passenger",
      "cashier",
      "cash_shift",
      "ticket",
      "refund",
    ];
    const missing = [];
    for (let i = 0; i < required.length; i++) {
      if (names.indexOf(required[i]) === -1) missing.push(required[i]);
    }
    if (missing.length)
      return res
        .status(500)
        .json({
          ok: false,
          message: `У базі ${process.env.DB_NAME || "zhd_kasa"} бракує таблиць: ${missing.join(", ")}. Застосуйте SQL-схему або міграцію.`,
        });
    const columns = {
      train: [
        "train_id",
        "category_id",
        "train_number",
        "route_name",
        "departure_station",
        "arrival_station",
        "travel_time",
      ],
      trip: [
        "trip_id",
        "train_id",
        "departure_datetime",
        "arrival_datetime",
        "status",
      ],
      route_station: [
        "route_station_id",
        "train_id",
        "station_name",
        "stop_order",
        "arrival_time",
        "departure_time",
        "stop_duration_minutes",
        "distance_from_start_km",
      ],
      carriage_type: [
        "carriage_type_id",
        "type_name",
        "seats_capacity",
        "bedding_cost",
        "has_air_conditioning",
        "has_power_outlets",
      ],
      carriage: [
        "carriage_id",
        "train_id",
        "carriage_type_id",
        "carriage_number_in_train",
        "status",
      ],
      seat: [
        "seat_id",
        "carriage_id",
        "seat_number",
        "seat_location",
        "price",
        "is_available",
      ],
      passenger: [
        "passenger_id",
        "last_name",
        "first_name",
        "middle_name",
        "phone_number",
        "email",
        "document_number",
        "discount_category",
        "birth_date",
      ],
      cash_shift: [
        "shift_id",
        "cashier_id",
        "opened_at",
        "closed_at",
        "opening_balance",
        "closing_balance",
        "status",
      ],
      ticket: [
        "ticket_id",
        "passenger_id",
        "shift_id",
        "seat_id",
        "trip_id",
        "ticket_number",
        "departure_station",
        "arrival_station",
        "fare_type",
        "includes_bedding",
        "services_json",
        "final_price",
        "purchase_date_time",
        "ticket_status",
      ],
      refund: [
        "refund_id",
        "ticket_id",
        "shift_id",
        "refund_receipt_number",
        "refund_date_time",
        "refund_reason",
        "retention_amount",
        "commission_fee",
        "refund_amount",
      ],
    };
    const columnRows = await runDBCommand(
      `SELECT TABLE_NAME,COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE()`,
    );
    const present = {};
    for (let i = 0; i < columnRows.length; i++) {
      present[columnRows[i].TABLE_NAME + "." + columnRows[i].COLUMN_NAME] =
        true;
    }
    const missingColumns = [];
    const tableNames = Object.keys(columns);
    for (let i = 0; i < tableNames.length; i++) {
      const tableName = tableNames[i];
      const fields = columns[tableName];
      for (let j = 0; j < fields.length; j++) {
        if (!present[tableName + "." + fields[j]]) {
          missingColumns.push(tableName + "." + fields[j]);
        }
      }
    }
    if (missingColumns.length)
      return res
        .status(500)
        .json({
          ok: false,
          database: process.env.DB_NAME || "zhd_kasa",
          tables: names.length,
          missingColumns,
          message:
            "Таблиці є, але схема застаріла або має інші назви колонок. Не запускайте bdtable.sql на цій базі; потрібна міграція, що відповідає відсутнім колонкам.",
        });
    res.json({
      ok: true,
      database: process.env.DB_NAME || "zhd_kasa",
      tables: names.length,
      columns: "compatible",
    });
  } catch (error) {
    let message = `Помилка MySQL: ${error.code || error.message}`;
    if (error.code === "ER_ACCESS_DENIED_ERROR") {
      message = "MySQL відхилив доступ. Перевірте DB_USER і DB_PASSWORD для root.";
    } else if (error.code === "ECONNREFUSED") {
      message = "MySQL не запущений або DB_HOST/DB_PORT неправильні.";
    } else if (error.code === "ER_BAD_DB_ERROR") {
      message = `База ${process.env.DB_NAME || "zhd_kasa"} не існує. Спочатку створіть її зі скрипта bdtable.sql.`;
    }
    res.status(500).json({ ok: false, message });
  }
});

app.use(async function (req, res, next) {
  try {
    const cashiers = await runDBCommand(
      "SELECT cashier_id,last_name,first_name,middle_name,employee_number,role FROM cashier WHERE cashier_id=1 AND is_active=1 LIMIT 1",
    );
    req.user = cashiers[0] || null;
    res.locals.currentUser = req.user;
    next();
  } catch (error) {
    next(error);
  }
});
app.get("/login", function (req, res) {
  res.redirect("/");
});
// Реєстрація маршрутів. Головна сторінка веде до покрокового оформлення.
app.use("/", bookingRoutes);
app.use("/", passengerRoutes);
app.use("/", ticketRoutes);
app.use("/", refundRoutes);
app.use("/", statRoutes);
app.use("/", shiftRoutes);
app.use("/", adminRoutes);

app.get("/filter_seats", function (req, res) {
  res.redirect("/?step=seats");
});

app.use(function (err, req, res, next) {
  console.error(err);
  let message = "Сталася внутрішня помилка. Деталі є в консолі сервера.";
  if (err.code === "ER_ACCESS_DENIED_ERROR") {
    message = "MySQL відхилив доступ. Перевірте DB_USER і DB_PASSWORD для root, потім перезапустіть сервер.";
  } else if (err.code === "ECONNREFUSED") {
    message = "Не вдалося підключитися до MySQL. Переконайтеся, що MySQL запущений.";
  } else if (err.code === "ER_NO_SUCH_TABLE" || err.code === "ER_BAD_FIELD_ERROR") {
    message = "Схема бази даних не відповідає застосунку. Зробіть резервну копію та застосуйте міграцію або створіть нову БД через bdtable.sql.";
  }
  res.status(500).send(message);
});

const PORT = Number(process.env.PORT || 3000);
app.listen(PORT, "127.0.0.1", function () {
  console.log(
    `Сервер успішно запущено на порту ${PORT}: http://localhost:${PORT}`,
  );
});
