const database = require("../db/connection");
const runDBCommand = database.runDBCommand;

exports.getAllPassengers = async function (req, res) {
  try {
    const passengers =
      await runDBCommand(`SELECT p.*,COUNT(t.ticket_id) AS tickets_count
            FROM passenger p LEFT JOIN ticket t ON t.passenger_id=p.passenger_id
            GROUP BY p.passenger_id ORDER BY p.last_name,p.first_name`);
    res.render("passenger", { passengers });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося завантажити пасажирів.");
  }
};

exports.getPassengerInfo = async function (req, res) {
  try {
    const inform = await runDBCommand(
      `SELECT p.*,t.ticket_id,t.ticket_number,t.departure_station,t.arrival_station,t.fare_type,t.includes_bedding,t.final_price,t.ticket_status,
            DATE_FORMAT(tp.departure_datetime,'%d.%m.%Y %H:%i') AS formatted_departure_date,
            DATE_FORMAT(t.purchase_date_time,'%d.%m.%Y %H:%i') AS formatted_purchase_date
            FROM passenger p LEFT JOIN ticket t ON t.passenger_id=p.passenger_id LEFT JOIN trip tp ON tp.trip_id=t.trip_id
            WHERE p.passenger_id=? ORDER BY t.purchase_date_time DESC`,
      [Number(req.params.id)],
    );
    if (!inform.length) return res.status(404).send("Пасажира не знайдено.");
    res.render("info", { inform });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося завантажити картку пасажира.");
  }
};

exports.getUpdatePassengerPage = async function (req, res) {
  try {
    const passengers = await runDBCommand(
      "SELECT * FROM passenger WHERE passenger_id=?",
      [Number(req.params.id)],
    );
    const passenger = passengers[0];
    if (!passenger) return res.status(404).send("Пасажира не знайдено.");
    res.render("update_passenger", { passenger });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося відкрити картку пасажира.");
  }
};

exports.updatePassenger = async function (req, res) {
  try {
    const b = req.body;
    await runDBCommand(
      `UPDATE passenger SET last_name=?,first_name=?,middle_name=?,phone_number=?,email=?,document_number=?,discount_category=?,birth_date=? WHERE passenger_id=?`,
      [
        b.last_name,
        b.first_name,
        b.middle_name || null,
        b.phone_number,
        b.email || null,
        b.document_number,
        b.discount_category,
        b.birth_date,
        Number(b.passenger_id),
      ],
    );
    res.json({ success: true, redirect: "/passengers" });
  } catch (e) {
    console.error(e);
    res
      .status(400)
      .json({ success: false, message: "Не вдалося оновити пасажира." });
  }
};

exports.deletePassenger = async function (req, res) {
  try {
    await runDBCommand("DELETE FROM passenger WHERE passenger_id=?", [
      Number(req.params.id),
    ]);
    res.json({ success: true, redirect: "/passengers" });
  } catch (e) {
    if (e.code === "ER_ROW_IS_REFERENCED_2")
      return res
        .status(400)
        .json({
          success: false,
          message:
            "Пасажира не можна видалити, доки в системі зберігається історія його квитків.",
        });
    console.error(e);
    res
      .status(500)
      .json({ success: false, message: "Не вдалося видалити пасажира." });
  }
};
