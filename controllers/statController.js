const database = require("../db/connection");
const runDBCommand = database.runDBCommand;

exports.dashboard = async function (req, res) {
  try {
    const now = new Date();
    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1);
    const tomorrow = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1);
    const sqlDate = (date) => `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}-${String(date.getDate()).padStart(2, "0")}`;
    const periodStart = sqlDate(monthStart);
    const periodEndExclusive = sqlDate(tomorrow);
    const reportResults = await Promise.all([
      // статистика за потягами
      runDBCommand(`SELECT tr.train_number,tr.route_name,COUNT(t.ticket_id) AS tickets_sold,
                COALESCE(SUM(t.final_price),0) AS revenue,COALESCE(ROUND(AVG(t.final_price),2),0) AS average_price
              FROM train tr LEFT JOIN trip tp ON tp.train_id=tr.train_id
              LEFT JOIN ticket t ON t.trip_id=tp.trip_id
                AND t.purchase_date_time >= ? AND t.purchase_date_time < ?
              GROUP BY tr.train_id ORDER BY tickets_sold DESC,revenue DESC`,
        [periodStart, periodEndExclusive]),
      // статистика за типами вагонів
      runDBCommand(`SELECT ct.type_name,COUNT(t.ticket_id) AS seats_sold,
                SUM(CASE WHEN t.ticket_status='refunded' THEN 1 ELSE 0 END) AS refunded_tickets,
                CASE
                  WHEN COUNT(t.ticket_id) = 0 THEN 0
                  ELSE ROUND(100.0 * SUM(CASE WHEN t.ticket_status='refunded' THEN 1 ELSE 0 END) / COUNT(t.ticket_id), 2)
                END AS refund_percent
              FROM carriage_type ct LEFT JOIN carriage c ON c.carriage_type_id=ct.carriage_type_id
              LEFT JOIN seat s ON s.carriage_id=c.carriage_id LEFT JOIN ticket t ON t.seat_id=s.seat_id
                AND t.purchase_date_time >= ? AND t.purchase_date_time < ?
              GROUP BY ct.carriage_type_id ORDER BY seats_sold DESC`,
        [periodStart, periodEndExclusive]),
      // Підраховуємо квитки для кожного рейсу. Найкращий рейс кожного потяга
      // буде першим у списку завдяки сортуванню за кількістю квитків і виручкою.
      runDBCommand(`SELECT tr.train_id,tr.train_number,tp.trip_id,tp.departure_datetime,
                COUNT(t.ticket_id) AS passenger_count,
                COALESCE(SUM(t.final_price),0) AS revenue
              FROM train tr
              JOIN trip tp ON tp.train_id=tr.train_id
              LEFT JOIN ticket t ON t.trip_id=tp.trip_id
                AND t.purchase_date_time >= ? AND t.purchase_date_time < ?
              GROUP BY tr.train_id,tr.train_number,tp.trip_id,tp.departure_datetime
              ORDER BY passenger_count DESC,revenue DESC,tp.departure_datetime ASC`,
        [periodStart, periodEndExclusive]),
      // статистика за станціями прибуття
      runDBCommand(`SELECT arrival_station,COUNT(*) AS tickets_count,
                SUM(CASE WHEN fare_type<>'повний' THEN 1 ELSE 0 END) AS discounted_count,
                COALESCE(SUM(final_price),0) AS revenue FROM ticket
              WHERE purchase_date_time >= ? AND purchase_date_time < ?
              GROUP BY arrival_station ORDER BY tickets_count DESC,revenue DESC`,
        [periodStart, periodEndExclusive]),
    ]);
    const byTrain = reportResults[0];
    const byCarriage = reportResults[1];
    const tripTotals = reportResults[2];
    const busiestTrips = [];
    const trainsAdded = [];

    // Беремо перший рейс кожного потяга зі вже відсортованого списку.
    for (let i = 0; i < tripTotals.length; i++) {
      const trip = tripTotals[i];

      if (trainsAdded.indexOf(trip.train_id) === -1) {
        busiestTrips.push(trip);
        trainsAdded.push(trip.train_id);
      }
    }
    const byStation = reportResults[3];
    res.render("analytics", {
      reports: { byTrain, byCarriage, busiestTrips, byStation },
      periodStart: monthStart.toLocaleDateString("uk-UA"),
      periodEnd: new Date(now.getFullYear(), now.getMonth(), now.getDate()).toLocaleDateString("uk-UA"),
    });
  } catch (error) {
    console.error(error);
    res
      .status(500)
      .send("Не вдалося сформувати аналітику. Перевірте схему БД.");
  }
};

exports.getPeriodStatForm = function (req, res) {
  const now = new Date();
  const today = now.toISOString().slice(0, 10);
  const firstDay = new Date(Date.UTC(now.getFullYear(), now.getMonth(), 1))
    .toISOString()
    .slice(0, 10);
  res.render("stat_period", { startDate: firstDay, endDate: today });
};

exports.getPeriodStatData = async function (req, res) {
  const startDate = String(req.body.startDate || "");
  const endDate = String(req.body.endDate || "");
  if (
    !/^\d{4}-\d{2}-\d{2}$/.test(startDate) ||
    !/^\d{4}-\d{2}-\d{2}$/.test(endDate) ||
    startDate > endDate
  ) {
    return res
      .status(400)
      .send(
        "Вкажіть коректний період: початкова дата має бути не пізніше кінцевої.",
      );
  }
  try {
    // Спершу рахуємо продажі та повернення окремими простими запитами.
    const sales = await runDBCommand(
      `SELECT arrival_station,COUNT(*) AS tickets_count,
              SUM(final_price) AS period_revenue
       FROM ticket
       WHERE purchase_date_time >= ?
         AND purchase_date_time < DATE_ADD(?, INTERVAL 1 DAY)
       GROUP BY arrival_station`,
      [startDate, startDate],
    );
    const refunds = await runDBCommand(
      `SELECT t.arrival_station,COUNT(*) AS refunds_count,
              SUM(r.refund_amount) AS refunded_sum,
              SUM(r.retention_amount) AS retention_sum
       FROM refund r
       JOIN ticket t ON t.ticket_id = r.ticket_id
       WHERE r.refund_date_time >= ?
         AND r.refund_date_time < DATE_ADD(?, INTERVAL 1 DAY)
       GROUP BY t.arrival_station`,
      [startDate, endDate],
    );

    // Збираємо загальний список станцій і додаємо до нього дані повернень.
    const stats = [];
    for (let i = 0; i < sales.length; i++) {
      stats.push({
        arrival_station: sales[i].arrival_station,
        tickets_count: sales[i].tickets_count,
        period_revenue: sales[i].period_revenue,
        refunds_count: 0,
        refunded_sum: 0,
        retention_sum: 0,
        net_profit: Number(sales[i].period_revenue),
      });
    }

    for (let i = 0; i < refunds.length; i++) {
      let stationStats = null;

      for (let j = 0; j < stats.length; j++) {
        if (stats[j].arrival_station === refunds[i].arrival_station) {
          stationStats = stats[j];
          break;
        }
      }

      if (stationStats === null) {
        stationStats = {
          arrival_station: refunds[i].arrival_station,
          tickets_count: 0,
          period_revenue: 0,
          refunds_count: 0,
          refunded_sum: 0,
          retention_sum: 0,
          net_profit: 0,
        };
        stats.push(stationStats);
      }

      stationStats.refunds_count = refunds[i].refunds_count;
      stationStats.refunded_sum = refunds[i].refunded_sum;
      stationStats.retention_sum = refunds[i].retention_sum;
      stationStats.net_profit =
        Number(stationStats.period_revenue) - Number(refunds[i].refunded_sum);
    }

    stats.sort(function (first, second) {
      if (second.tickets_count !== first.tickets_count) {
        return second.tickets_count - first.tickets_count;
      }
      return first.arrival_station.localeCompare(second.arrival_station);
    });
    const returnTotal = await runDBCommand(
      `SELECT COUNT(*) AS refunds_count,COALESCE(SUM(refund_amount),0) AS refunded_sum,
                COALESCE(SUM(retention_amount),0) AS retention_sum FROM refund WHERE refund_date_time>=? AND refund_date_time<DATE_ADD(?,INTERVAL 1 DAY)`,
      [startDate, endDate],
    );
    res.render("dataStat", {
      stats,
      startDate,
      endDate,
      currentDate: new Date().toLocaleDateString("uk-UA"),
      periodRefunds: returnTotal[0],
    });
  } catch (error) {
    console.error(error);
    res.status(500).send("Не вдалося сформувати звіт за період.");
  }
};
