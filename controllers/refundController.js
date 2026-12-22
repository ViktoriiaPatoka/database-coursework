const database = require("../db/connection");
const runDBCommand = database.runDBCommand;
const withTransaction = database.withTransaction;
const refundCommission = Number(process.env.REFUND_COMMISSION || 20);

function calculateRefundAmounts(ticket, hoursUntilDeparture) {
  let retentionRate = 1;

  if (hoursUntilDeparture > 24) {
    retentionRate = 0.1;
  } else if (hoursUntilDeparture >= 9) {
    retentionRate = 0.5;
  }

  const ticketPrice = Number(ticket.final_price);
  const retention = Number((ticketPrice * retentionRate).toFixed(2));
  const refundAmount = Math.max(
    0,
    Number((ticketPrice - retention - refundCommission).toFixed(2)),
  );

  return {
    retention: retention,
    refundAmount: refundAmount,
  };
}

async function quote(ticketId) {
  const ticketRows = await runDBCommand(
    `SELECT t.ticket_id,t.ticket_number,t.final_price,t.ticket_status,t.departure_station,t.arrival_station,
        tp.departure_datetime,TIMESTAMPDIFF(SECOND,NOW(),tp.departure_datetime)/3600 AS hours_to_departure,
        tr.train_number,tr.route_name,p.last_name,p.first_name,p.middle_name,
        c.carriage_number_in_train,s.seat_number
        FROM ticket t JOIN passenger p ON p.passenger_id=t.passenger_id
        LEFT JOIN trip tp ON tp.trip_id=t.trip_id LEFT JOIN train tr ON tr.train_id=tp.train_id
        LEFT JOIN seat s ON s.seat_id=t.seat_id LEFT JOIN carriage c ON c.carriage_id=s.carriage_id
        WHERE t.ticket_id=?`,
    [ticketId],
  );
  const ticket = ticketRows[0];
  if (!ticket) return null;
  const hours = Number(ticket.hours_to_departure);
  if (hours <= 0)
    throw new Error("Повернення після відправлення рейсу не оформлюється.");
  if (ticket.ticket_status !== "active")
    throw new Error("За цим квитком уже проведено повернення.");
  const amounts = calculateRefundAmounts(ticket, hours);
  ticket.hours_to_departure = Number(hours.toFixed(1));
  ticket.retention_amount = amounts.retention;
  ticket.commission_fee = refundCommission;
  ticket.refund_amount = amounts.refundAmount;
  return ticket;
}

exports.getAllRefunds = async function (req, res) {
  try {
    const refunds =
      await runDBCommand(`SELECT r.*,t.ticket_number,p.last_name,p.first_name,cs.shift_id
            FROM refund r JOIN ticket t ON t.ticket_id=r.ticket_id JOIN passenger p ON p.passenger_id=t.passenger_id
            JOIN cash_shift cs ON cs.shift_id=r.shift_id ORDER BY r.refund_date_time DESC`);
    res.render("refund", { refunds });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося завантажити повернення.");
  }
};

exports.quote = async function (req, res) {
  try {
    const number = String(req.query.ticket_number || "").trim();
    if (!number)
      return res
        .status(400)
        .json({ success: false, message: "Введіть номер квитка." });
    const rows = await runDBCommand(
      "SELECT ticket_id FROM ticket WHERE ticket_number=?",
      [number],
    );
    if (!rows.length)
      return res
        .status(404)
        .json({ success: false, message: "Квиток не знайдено." });
    const data = await quote(rows[0].ticket_id);
    res.json({ success: true, quote: data });
  } catch (e) {
    res.status(400).json({ success: false, message: e.message });
  }
};

exports.issue = async function (req, res) {
  try {
    const ticketId = Number(req.body.ticket_id);
    const reason = String(req.body.refund_reason || "").trim();
    if (!ticketId || !reason)
      throw new Error("Оберіть квиток і вкажіть причину повернення.");
    const refundId = await withTransaction(async function (connection) {
      // Перевірка касира
      const cashierResult = await connection.execute(
        "SELECT cashier_id FROM cashier WHERE cashier_id=? AND is_active=1 FOR UPDATE",
        [req.user.cashier_id],
      );
      const cashiers = cashierResult[0];
      if (!cashiers.length)
        throw new Error("Єдиний касир недоступний. Перевірте таблицю cashier.");
      // Перевірка касової зміни
      const shiftResult = await connection.execute(
        "SELECT shift_id FROM cash_shift WHERE status='відкрита' AND cashier_id=? ORDER BY opened_at DESC LIMIT 1 FOR UPDATE",
        [req.user.cashier_id],
      );
      const shifts = shiftResult[0];
      if (!shifts.length) throw new Error("Спочатку відкрийте касову зміну.");
      const shiftId = shifts[0].shift_id;
      // Перевірка квитка
      const ticketResult = await connection.execute(
        `SELECT t.ticket_id,t.ticket_number,t.final_price,t.ticket_status,tp.departure_datetime,
                TIMESTAMPDIFF(SECOND,NOW(),tp.departure_datetime)/3600 AS hours_to_departure
                FROM ticket t LEFT JOIN trip tp ON tp.trip_id=t.trip_id LEFT JOIN seat s ON s.seat_id=t.seat_id
                WHERE t.ticket_id=? FOR UPDATE`,
        [ticketId],
      );
      const tickets = ticketResult[0];
      const t = tickets[0];
      if (!t || t.ticket_status !== "active")
        throw new Error(
          "Активний квиток не знайдено або повернення вже проведене.",
        );
      const hours = Number(t.hours_to_departure);
      if (hours <= 0)
        throw new Error("Повернення після відправлення рейсу не оформлюється.");
      // Розрахунок і створення квитанції
      const amounts = calculateRefundAmounts(t, hours);
      const receipt = `RF-${Date.now()}-${Math.floor(Math.random() * 900 + 100)}`;
      const createdResult = await connection.execute(
        `INSERT INTO refund(ticket_id,shift_id,refund_receipt_number,refund_date_time,refund_reason,retention_amount,commission_fee,refund_amount)
                VALUES(?,?,?,NOW(),?,?,?,?)`,
        [
          ticketId,
          shiftId,
          receipt,
          reason,
          amounts.retention,
          refundCommission,
          amounts.refundAmount,
        ],
      );
      const created = createdResult[0];
      // Зміна статусу квитка
      await connection.execute(
        "UPDATE ticket SET ticket_status='refunded' WHERE ticket_id=?",
        [ticketId],
      );
      return created.insertId;
    });
    res.redirect(`/refund/print/${refundId}`);
  } catch (e) {
    console.error(e);
    res
      .status(400)
      .send(
        `<h2>Не вдалося оформити повернення</h2><p>${String(e.message).replace(/[<>]/g, "")}</p><a href="/refund">Повернутися</a>`,
      );
  }
};

exports.print = async function (req, res) {
  try {
    const refundRows = await runDBCommand(
      `SELECT r.*,DATE_FORMAT(r.refund_date_time,'%d.%m.%Y %H:%i') AS formatted_refund_date,
            t.ticket_number,t.final_price,t.departure_station,t.arrival_station,p.last_name,p.first_name,p.middle_name,
            tr.train_number,tr.route_name,c.carriage_number_in_train,s.seat_number,cs.shift_id,ca.last_name AS cashier_last_name,ca.first_name AS cashier_first_name
          FROM refund r JOIN ticket t ON t.ticket_id=r.ticket_id JOIN passenger p ON p.passenger_id=t.passenger_id
          LEFT JOIN trip tp ON tp.trip_id=t.trip_id LEFT JOIN train tr ON tr.train_id=tp.train_id
          LEFT JOIN seat s ON s.seat_id=t.seat_id LEFT JOIN carriage c ON c.carriage_id=s.carriage_id
          JOIN cash_shift cs ON cs.shift_id=r.shift_id JOIN cashier ca ON ca.cashier_id=cs.cashier_id
          WHERE r.refund_id=?`,
      [Number(req.params.id)],
    );
    const refund = refundRows[0];
    if (!refund) return res.status(404).send("Квитанцію не знайдено.");
    res.render("print_refund", { refund });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося сформувати квитанцію.");
  }
};
