const express = require("express");
const router = express.Router();
const refundController = require("../controllers/refundController");

// Маршрути для роботи з поверненнями
router.get("/refund", refundController.getAllRefunds);
router.get("/api/refund-quote", refundController.quote);
router.post("/refund/issue", refundController.issue);
router.get("/refund/print/:id", refundController.print);

module.exports = router;
