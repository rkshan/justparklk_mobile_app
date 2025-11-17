const express = require('express');
const router = express.Router();
const bookingController = require('../controllers/bookingcontroller');
const { verifyToken, requireRole } = require('../middlewares/authmiddleware');

// POST /create - Create new booking endpoint (Protected - requires authentication)
// Creates a new parking booking for authenticated user
// Body: { driver_id, parking_id, slot_number, date, start_time, end_time, total_price }
// Returns: { success, bookingId, message } or error
router.post('/create', verifyToken, bookingController.createBooking);

// GET /user/:userId - Get all bookings for a user (Protected - requires authentication)
// Retrieves all bookings for the specified user ID
// Params: userId
// Returns: { success, data: [bookings], count } or error
router.get('/user/:userId', verifyToken, (req, res) => {
    console.log("📋 Getting user bookings");
    
    const userId = req.params.userId;
    const db = require('../Config/db');
    
    const sql = `
        SELECT b.*, p.location, p.title as parking_name 
        FROM booking b 
        LEFT JOIN parking p ON b.parking_id = p.id 
        WHERE b.driver_id = ? 
        ORDER BY b.date DESC, b.start_time DESC
    `;
    
    db.query(sql, [userId], (err, results) => {
        if (err) {
            console.error('❌ Error fetching user bookings:', err);
            return res.status(500).json({
                success: false,
                error: err.message
            });
        }

        console.log(`✅ Found ${results.length} bookings for user`);
        res.json({
            success: true,
            data: results,
            count: results.length
        });
    });
});

// Get booking details by ID (Protected - requires authentication)
router.get('/:bookingId', verifyToken, bookingController.getBooking);

// Update booking status (Protected - requires authentication)
router.patch('/:bookingId/status', verifyToken, bookingController.updateBookingStatus);

// Cancel booking (Protected - requires authentication, driver only)
router.patch('/:bookingId/cancel', verifyToken, requireRole(['driver']), bookingController.cancelBooking);

// Extend booking (Protected - requires authentication, driver only)
router.patch('/:bookingId/extend', verifyToken, requireRole(['driver']), bookingController.extendBooking);

module.exports = router;
