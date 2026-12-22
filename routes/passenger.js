const express = require("express");
const router = express.Router();
const passengerController = require("../controllers/passengerController");

// Маршрути для роботи з пасажирами
router.get("/passengers", passengerController.getAllPassengers);
router.get("/info/:id", passengerController.getPassengerInfo);
router.get("/passenger/update/:id", passengerController.getUpdatePassengerPage);
router.put("/passenger/update", passengerController.updatePassenger);
router.delete("/passenger/delete/:id", passengerController.deletePassenger);

module.exports = router;
