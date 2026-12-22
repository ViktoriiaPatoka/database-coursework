const mysql = require("mysql2/promise");

const pool = mysql.createPool({
  host: process.env.DB_HOST || "localhost",
  user: process.env.DB_USER || "root",
  password: process.env.DB_PASSWORD || "",
  database: process.env.DB_NAME || "zhd_kasa",
  waitForConnections: true,
  connectionLimit: 10,
  dateStrings: true,
});

async function runDBCommand(sqlQuery, params = []) {
  const queryResult = await pool.execute(sqlQuery, params);
  return queryResult[0];
}

async function withTransaction(work) {
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const result = await work(connection);
    await connection.commit();
    return result;
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }
}

module.exports = { runDBCommand, withTransaction, pool };
