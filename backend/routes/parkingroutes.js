const express = require('express');
const router = express.Router();
const parkingController = require('../controllers/parkingcontroller');

// GET /search - Search parking spaces
// Query params: { area, date, fromTime, toTime }
// Returns: { success, data: [parking spaces], count, searchParams } or error
router.get('/search', parkingController.searchParking);

// GET / - Get all parking spaces
// Returns: { success, data: [parking spaces], count } or error
router.get('/', parkingController.getAllParking);

// GET /:parkingId - Get parking space by ID
// Params: parkingId
// Returns: { success, data: parking space } or error
router.get('/:parkingId', parkingController.getParkingById);

// POST /check-availability - Check parking availability
// Body: { parking_id, arrivalTime, departureTime, date }
// Returns: { success, available, availableSlots, message } or error
router.post('/check-availability', parkingController.checkAvailability);

module.exports = router;
