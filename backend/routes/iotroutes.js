const express = require('express');
const router = express.Router();
const iotController = require('../controllers/iotcontroller');

// POST /update - Update slot status from IoT device
// Body: { parkingId, slotNumber, status }
// Returns: { success, message, data } or error
router.post('/update', iotController.updateSlotFromIoT);

// GET /status/:parkingId - Get current slot status for parking spot
// Params: parkingId
// Returns: { success, data } or error
router.get('/status/:parkingId', iotController.getSlotStatus);

// GET /history/:parkingId - Get slot history logs
// Params: parkingId
// Query: limit (optional, default 50)
// Returns: { success, history } or error
router.get('/history/:parkingId', iotController.getSlotHistory);

module.exports = router;
