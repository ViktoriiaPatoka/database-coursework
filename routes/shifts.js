const express = require("express");
const router = express.Router();
const shifts = require("../controllers/shiftController");
router.get("/shifts", shifts.page);
router.post("/shifts/open", shifts.open);
router.post("/shifts/:id/close", shifts.close);
router.get("/shifts/:id/report", shifts.print);
module.exports = router;
