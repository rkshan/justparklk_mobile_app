const express = require('express');
const router = express.Router();
const paymentController = require('../controllers/paymentcontroller');

// Process payment
router.post('/process', paymentController.processPayment);

// Confirm payment
router.post('/confirm', paymentController.confirmPayment);

// Get payment details by booking ID (SPECIFIC ROUTE FIRST)
router.get('/booking/:bookingId', paymentController.getPaymentByBooking);

// Get payment details by payment ID (GENERIC ROUTE LAST)
router.get('/:paymentId', paymentController.getPayment);

module.exports = router;
