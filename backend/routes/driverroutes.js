const express = require('express');
const router = express.Router();
const driverController = require('../controllers/drivercontroller');
const authMiddleware = require('../middlewares/authmiddleware');

// Apply authentication middleware to all routes
router.use(authMiddleware.verifyToken);
router.use(authMiddleware.requireRole(['driver']));

// Driver dashboard routes
router.get('/bookings', driverController.getDriverBookings);
router.get('/stats', driverController.getDriverStats);

module.exports = router;
