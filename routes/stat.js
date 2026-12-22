const express = require("express");
const router = express.Router();
const statController = require("../controllers/statController");

// Маршрути для формування аналітики
router.get("/statistics", statController.dashboard);
router.get("/stat_destination", statController.dashboard);
router.get("/stat_period", statController.getPeriodStatForm);
router.post("/getData", statController.getPeriodStatData);

module.exports = router;
