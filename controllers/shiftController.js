const database = require("../db/connection");
const runDBCommand = database.runDBCommand;
const withTransaction = database.withTransaction;

async function shiftSummary(shiftId) {
  // Підрахунок проданих квитків, Загальна сума продажів, Кількість повернень, Загальна сума повернень, Розрахунок кінцевого балансу
  const rows = await runDBCommand(
    `SELECT cs.shift_id,cs.cashier_id,cs.opened_at,cs.closed_at,cs.opening_balance,cs.closing_balance,cs.status,
        c.last_name,c.first_name,c.middle_name,c.employee_number,
        COUNT(DISTINCT t.ticket_id) AS tickets_sold,COALESCE((SELECT SUM(t0.final_price) FROM ticket t0 WHERE t0.shift_id=cs.shift_id),0) AS sales_total,
        (SELECT COUNT(*) FROM refund r WHERE r.shift_id=cs.shift_id) AS refunds_count,
        (SELECT COALESCE(SUM(r.refund_amount),0) FROM refund r WHERE r.shift_id=cs.shift_id) AS refunds_total,
        cs.opening_balance
        +COALESCE((SELECT SUM(t2.final_price) 
          FROM ticket t2 
          WHERE t2.shift_id=cs.shift_id),0)
        -COALESCE((SELECT SUM(r2.refund_amount) 
          FROM refund r2 
          WHERE r2.shift_id=cs.shift_id),0) 
        AS calculated_balance
      FROM cash_shift cs JOIN cashier c ON c.cashier_id=cs.cashier_id
      LEFT JOIN ticket t ON t.shift_id=cs.shift_id WHERE cs.shift_id=? GROUP BY cs.shift_id`,
    [shiftId],
  );
  return rows;
}

exports.page = async function (req, res) {
  try {
    const shifts = await runDBCommand(
      `SELECT cs.shift_id,cs.cashier_id,cs.opened_at,cs.closed_at,cs.opening_balance,cs.closing_balance,cs.status,
                (SELECT COUNT(*) FROM ticket t WHERE t.shift_id=cs.shift_id) AS tickets_sold,
                (SELECT COALESCE(SUM(t.final_price),0) FROM ticket t WHERE t.shift_id=cs.shift_id) AS sales_total,
                (SELECT COUNT(*) FROM refund r WHERE r.shift_id=cs.shift_id) AS refunds_count,
                (SELECT COALESCE(SUM(r.refund_amount),0) FROM refund r WHERE r.shift_id=cs.shift_id) AS refunds_total,
                cs.opening_balance+(SELECT COALESCE(SUM(t.final_price),0) FROM ticket t WHERE t.shift_id=cs.shift_id)
                  -(SELECT COALESCE(SUM(r.refund_amount),0) FROM refund r WHERE r.shift_id=cs.shift_id) AS calculated_balance
            FROM cash_shift cs JOIN cashier c ON c.cashier_id=cs.cashier_id
            WHERE cs.cashier_id=? ORDER BY cs.opened_at DESC`,
      [req.user.cashier_id],
    );
    res.render("shifts", { shifts });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося завантажити касові зміни.");
  }
};

exports.open = async function (req, res) {
  try {
    const cashierId = Number(req.user.cashier_id),
      balance = Number(req.body.opening_balance);
    if (!cashierId || !Number.isFinite(balance) || balance < 0)
      return res.status(400).send("Перевірте касира та початковий баланс.");
    await withTransaction(async function (connection) {
      await connection.execute(
        "SELECT cashier_id FROM cashier WHERE cashier_id=? FOR UPDATE",
        [cashierId],
      );
      const activeResult = await connection.execute(
        "SELECT shift_id FROM cash_shift WHERE cashier_id=? AND status='відкрита' FOR UPDATE",
        [cashierId],
      );
      const active = activeResult[0];
      if (active.length)
        throw new Error("Спочатку закрийте власну поточну касову зміну.");
      await connection.execute(
        "INSERT INTO cash_shift(cashier_id,opened_at,opening_balance,status) VALUES(?,NOW(),?,'відкрита')",
        [cashierId, balance],
      );
    });
    res.redirect("/shifts");
  } catch (e) {
    res.status(400).send(e.message);
  }
};

exports.close = async function (req, res) {
  try {
    const shiftId = Number(req.params.id);
    await withTransaction(async function (connection) {
      const shiftResult = await connection.execute(
        "SELECT shift_id,opening_balance FROM cash_shift WHERE shift_id=? AND cashier_id=? AND status='відкрита' FOR UPDATE",
        [shiftId, req.user.cashier_id],
      );
      const rows = shiftResult[0];
      if (!rows.length) throw new Error("Відкриту зміну не знайдено.");
      const salesResult = await connection.execute(
        "SELECT COALESCE(SUM(final_price),0) AS amount FROM ticket WHERE shift_id=?",
        [shiftId],
      );
      const sales = salesResult[0];
      const refundsResult = await connection.execute(
        "SELECT COALESCE(SUM(refund_amount),0) AS amount FROM refund WHERE shift_id=?",
        [shiftId],
      );
      const refunds = refundsResult[0];
      const balance =
        Number(rows[0].opening_balance) +
        Number(sales[0].amount) -
        Number(refunds[0].amount);
      await connection.execute(
        "UPDATE cash_shift SET closed_at=NOW(),closing_balance=?,status='закрита' WHERE shift_id=?",
        [balance, shiftId],
      );
    });
    res.redirect("/shifts");
  } catch (e) {
    res.status(400).send(e.message);
  }
};

exports.print = async function (req, res) {
  try {
    const rows = await shiftSummary(Number(req.params.id));
    if (!rows.length) return res.status(404).send("Зміну не знайдено.");
    if (Number(rows[0].cashier_id) !== Number(req.user.cashier_id))
      return res.status(403).send("Зміну не знайдено.");
    res.render("shift_report", { shift: rows[0] });
  } catch (e) {
    console.error(e);
    res.status(500).send("Не вдалося сформувати денний звіт.");
  }
};
