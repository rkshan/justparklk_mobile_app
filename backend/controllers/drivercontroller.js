const db = require('../Config/db');

/**
 * Gets all bookings for the authenticated driver
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getDriverBookings = (req, res) => {
    const userId = req.user.userId;

    const sql = `
        SELECT
            b.*,
            p.title as parking_name,
            p.location as parking_location,
            p.price_per_hour,
            u.full_name as driver_name,
            u.email as driver_email,
            u.phone_number as driver_phone
        FROM booking b
        JOIN parking p ON b.parking_id = p.id
        JOIN users u ON b.driver_id = u.id
        WHERE b.driver_id = ?
        ORDER BY b.created_at DESC
    `;

    db.query(sql, [userId], (err, results) => {
        if (err) {
            console.error("Error fetching driver bookings:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch bookings"
            });
        }

        // Separate active and completed bookings
        const now = new Date();
        const activeBookings = [];
        const bookingHistory = [];

        results.forEach(booking => {
            const bookingStartTime = new Date(`${booking.date} ${booking.start_time}`);
            const bookingEndTime = new Date(`${booking.date} ${booking.end_time}`);

            // Active: Currently ongoing (now is between start and end time) OR upcoming (start time is in future)
            // AND status is not cancelled or completed
            const isActive = (now >= bookingStartTime && now <= bookingEndTime) || 
                           (bookingStartTime > now);
            const isNotFinished = booking.status !== 'cancelled' && booking.status !== 'completed';

            if (isActive && isNotFinished) {
                activeBookings.push({
                    id: booking.id,
                    parkingName: booking.parking_name,
                    location: booking.parking_location,
                    date: booking.date,
                    startTime: booking.start_time,
                    endTime: booking.end_time,
                    status: booking.status,
                    price: booking.total_price,
                    vehicleType: booking.vehicle_type,
                    parkingId: booking.parking_id
                });
            } else {
                bookingHistory.push({
                    id: booking.id,
                    parkingName: booking.parking_name,
                    location: booking.parking_location,
                    date: booking.date,
                    startTime: booking.start_time,
                    endTime: booking.end_time,
                    status: booking.status,
                    price: booking.total_price,
                    vehicleType: booking.vehicle_type,
                    parkingId: booking.parking_id,
                    rating: booking.rating || null
                });
            }
        });

        res.json({
            success: true,
            activeBookings: activeBookings,
            bookingHistory: bookingHistory
        });
    });
};

/**
 * Gets driver dashboard statistics
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getDriverStats = (req, res) => {
    const userId = req.user.userId;

    // Get total bookings count
    const totalBookingsSql = "SELECT COUNT(*) as total FROM booking WHERE driver_id = ?";

    // Get active bookings count
    const activeBookingsSql = `
        SELECT COUNT(*) as active
        FROM booking
        WHERE driver_id = ? AND status IN ('confirmed', 'pending')
        AND DATE(CONCAT(date, ' ', end_time)) > NOW()
    `;

    // Get completed bookings count
    const completedBookingsSql = `
        SELECT COUNT(*) as completed
        FROM booking
        WHERE driver_id = ? AND status = 'completed'
    `;

    // Get total spent
    const totalSpentSql = "SELECT SUM(total_price) as spent FROM booking WHERE driver_id = ? AND status = 'completed'";

    // Execute all queries
    db.query(totalBookingsSql, [userId], (err, totalResult) => {
        if (err) {
            console.error("Error fetching total bookings:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch driver statistics"
            });
        }

        db.query(activeBookingsSql, [userId], (err, activeResult) => {
            if (err) {
                console.error("Error fetching active bookings:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to fetch driver statistics"
                });
            }

            db.query(completedBookingsSql, [userId], (err, completedResult) => {
                if (err) {
                    console.error("Error fetching completed bookings:", err.message);
                    return res.status(500).json({
                        success: false,
                        message: "Failed to fetch driver statistics"
                    });
                }

                db.query(totalSpentSql, [userId], (err, spentResult) => {
                    if (err) {
                        console.error("Error fetching total spent:", err.message);
                        return res.status(500).json({
                            success: false,
                            message: "Failed to fetch driver statistics"
                        });
                    }

                    res.json({
                        success: true,
                        stats: {
                            totalBookings: totalResult[0].total || 0,
                            activeBookings: activeResult[0].active || 0,
                            completedBookings: completedResult[0].completed || 0,
                            totalSpent: spentResult[0].spent || 0
                        }
                    });
                });
            });
        });
    });
};

module.exports = {
    getDriverBookings,
    getDriverStats
};
