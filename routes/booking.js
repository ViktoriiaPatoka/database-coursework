const express = require("express");
const router = express.Router();
const booking = require("../controllers/bookingController");

router.get("/", booking.home);
router.get("/api/trips", booking.searchTrips);
router.get("/api/passengers/search", booking.searchPassengers);
router.post("/api/calculate-price", booking.calculatePrice);
router.post("/add-ticket", booking.purchase);

module.exports = router;
