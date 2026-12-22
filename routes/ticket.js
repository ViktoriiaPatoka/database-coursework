const express = require("express");
const router = express.Router();
const ticketController = require("../controllers/ticketController");

// Маршрути для роботи з квитками
router.get("/ticket", ticketController.getAllTickets);
router.get("/ticket/print/:id", ticketController.print);
router.get("/ticket/update/:id", ticketController.getUpdateTicketPage);
router.put("/ticket/update", ticketController.updateTicket);
router.delete("/ticket/delete/:id", ticketController.deleteTicket);

module.exports = router;
