const database = require("../db/connection");
const runDBCommand = database.runDBCommand;

exports.getAllTickets = async function (req, res) {
  try {
    const search = String(req.query.q || "").trim();
    const tickets = await runDBCommand(
      `SELECT t.ticket_id,t.ticket_number,t.fare_type,t.final_price,t.purchase_date_time,t.ticket_status,
            t.departure_station,t.arrival_station,tp.departure_datetime,tp.arrival_datetime,tr.train_number,
            p.last_name,p.first_name,p.middle_name,c.carriage_number_in_train,s.seat_number
          FROM ticket t JOIN passenger p ON p.passenger_id=t.passenger_id
          LEFT JOIN trip tp ON tp.trip_id=t.trip_id LEFT JOIN train tr ON tr.train_id=tp.train_id
          LEFT JOIN seat s ON s.seat_id=t.seat_id LEFT JOIN carriage c ON c.carriage_id=s.carriage_id
          WHERE (?='' OR t.ticket_number LIKE CONCAT('%',?,'%') 
          OR p.last_name LIKE CONCAT('%',?,'%') 
          OR p.first_name LIKE CONCAT('%',?,'%'))
          ORDER BY t.purchase_date_time DESC`,
      [search, search, search, search],
    );
    res.render("ticket", { tickets, search });
  } 
  
  catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося завантажити квитки.");
  }
};

exports.getUpdateTicketPage = async function (req, res) {
  try {
    const ticketRows = await runDBCommand(
      "SELECT ticket_id,ticket_number,passenger_id,ticket_status FROM ticket WHERE ticket_id=?",
      [Number(req.params.id)],
    );
    const ticket = ticketRows[0];
    if (!ticket) return res.status(404).send("Квиток не знайдено.");
    if (ticket.ticket_status !== "active")
      return res
        .status(400)
        .send(
          "Повернений квиток збережено як фінансовий документ і його не можна редагувати.",
        );
    const passengers = await runDBCommand(
      "SELECT passenger_id,last_name,first_name,middle_name,document_number FROM passenger ORDER BY last_name,first_name",
    );
    res.render("update_ticket", { ticket, passengers });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося відкрити квиток для редагування.");
  }
};

exports.updateTicket = async function (req, res) {
  try {
    const ticketId = Number(req.body.ticket_id);
    const passengerId = Number(req.body.passenger_id);
    const ticketRows = await runDBCommand(
      "SELECT ticket_id FROM ticket WHERE ticket_id=? AND ticket_status='active'",
      [ticketId],
    );
    const ticket = ticketRows[0];
    if (!ticket)
      return res
        .status(400)
        .json({ success: false, message: "Активний квиток не знайдено." });
    await runDBCommand("UPDATE ticket SET passenger_id=? WHERE ticket_id=?", [
      passengerId,
      ticketId,
    ]);
    res.json({ success: true, redirect: "/ticket" });
  } catch (e) {
    console.error(e);
    res
      .status(400)
      .json({ success: false, message: "Не вдалося оновити пасажира квитка." });
  }
};

exports.print = async function (req, res) {
  try {
    const ticketRows = await runDBCommand(
      `SELECT t.*,p.last_name,p.first_name,p.middle_name,p.document_number,
            tr.train_number,tr.route_name,tp.departure_datetime,tp.arrival_datetime,
            c.carriage_number_in_train,s.seat_number,s.seat_location,cs.shift_id,ca.last_name AS cashier_last_name,ca.first_name AS cashier_first_name
          FROM ticket t JOIN passenger p ON p.passenger_id=t.passenger_id
          LEFT JOIN trip tp ON tp.trip_id=t.trip_id LEFT JOIN train tr ON tr.train_id=tp.train_id
          LEFT JOIN seat s ON s.seat_id=t.seat_id LEFT JOIN carriage c ON c.carriage_id=s.carriage_id
          LEFT JOIN cash_shift cs ON cs.shift_id=t.shift_id LEFT JOIN cashier ca ON ca.cashier_id=cs.cashier_id
          WHERE t.ticket_id=?`,
      [Number(req.params.id)],
    );
    const ticket = ticketRows[0];
    if (!ticket) return res.status(404).send("Квиток не знайдено.");
    let services = {};
    try {
      services =
        typeof ticket.services_json === "string"
          ? JSON.parse(ticket.services_json)
          : ticket.services_json || {};
    } catch {}
    const serviceNames = {
      bedding: "Постільна білизна",
      coffee: "Кава",
      tea: "Чай",
      luggage: "Додатковий багаж",
      pet: "Перевезення тварини",
    };
    const serviceKeys = Object.keys(serviceNames);
    const selectedServices = [];
    for (let i = 0; i < serviceKeys.length; i++) {
      if (services[serviceKeys[i]])
        selectedServices.push(serviceNames[serviceKeys[i]]);
    }
    ticket.servicesText = selectedServices.join(", ");
    res.render("ticket_document", { ticket });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося сформувати квиток.");
  }
};

exports.deleteTicket = async function (req, res) {
  try {
    const id = Number(req.params.id);
    const rows = await runDBCommand(
      "SELECT ticket_id FROM ticket WHERE ticket_id=? AND ticket_status='refunded' AND NOT EXISTS (SELECT 1 FROM refund WHERE refund.ticket_id=ticket.ticket_id)",
      [id],
    );
    if (!rows.length)
      return res
        .status(400)
        .json({
          success: false,
          message:
            "Квиток є частиною фінансової історії або ще активний. Його не можна видалити.",
        });
    await runDBCommand("DELETE FROM ticket WHERE ticket_id=?", [id]);
    res.json({ success: true, redirect: "/ticket" });
  } catch (e) {
    console.error(e);
    res
      .status(500)
      .json({ success: false, message: "Не вдалося видалити квиток." });
  }
};
