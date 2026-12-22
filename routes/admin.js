const express = require("express");
const router = express.Router();
const admin = require("../controllers/adminController");
router.get("/admin", admin.page);
router.post("/admin/api/:resource", admin.create);
router.put("/admin/api/:resource/:id", admin.update);
router.delete("/admin/api/:resource/:id", admin.remove);
module.exports = router;
