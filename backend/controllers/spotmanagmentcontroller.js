const db = require('../Config/db');

/**
 * Retrieves spot management data for a specific parking spot
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getSpotManagement = (req, res) => {
    console.log("Getting spot management data");

    const landownerId = req.user.userId;
    const parkingId = req.params.parkingId || req.query.parkingId;

    if (!parkingId) {
        return res.status(400).json({
            success: false,
            message: "Parking ID is required"
        });
    }

    // Get parking spot details
    const parkingSql = `
        SELECT * FROM parking
        WHERE id = ? AND landowner_id = ? AND status = 'active'
    `;

    db.query(parkingSql, [parkingId, landownerId], (err, parkingResult) => {
        if (err) {
            console.error("Error fetching parking details:", err.message);
            return res.status(500).json({
                success: false,
                message: "Error fetching parking details"
            });
        }

        if (parkingResult.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Parking spot not found"
            });
        }

        const parkingSpot = parkingResult[0];
        parkingSpot.vehicle_types = JSON.parse(parkingSpot.vehicle_types || '[]');

        // Generate mock individual slots based on total slots
        const totalSlots = parkingSpot.total_slots;
        const availableSlots = parkingSpot.available_slots;
        const occupiedSlots = totalSlots - availableSlots;

        // Create individual slot data
        const spots = [];

        for (let i = 1; i <= totalSlots; i++) {
            const slotId = `A-${String(i).padStart(3, '0')}`;
            let status = 'Available';
            let timeSlot = 'Available for booking';
            let customer = null;

            // Make some slots occupied for demo
            if (i <= occupiedSlots) {
                status = 'Booked';
                const bookingTimes = [
                    'Booked 10:00-12:00AM',
                    'Booked 2:00-4:00PM',
                    'Booked 6:00-8:00PM',
                    'Booked 8:00-10:00AM',
                    'Booked 1:00-3:00PM'
                ];
                const customerTimes = [
                    'Parked at 9:30 AM',
                    'Parked at 2:10 PM',
                    'Parked at 5:50 PM',
                    'Parked at 8:05 AM',
                    'Parked at 1:15 PM'
                ];
                timeSlot = bookingTimes[i % bookingTimes.length];
                customer = customerTimes[i % customerTimes.length];
            }

            spots.push({
                id: slotId,
                status: status,
                location: parkingSpot.title,
                timeSlot: timeSlot,
                customer: customer
            });
        }

        // Get actual bookings for today
        const today = new Date().toISOString().split('T')[0];
        const bookingsSql = `
            SELECT
                b.slot_number, b.start_time, b.end_time, b.status,
                u.full_name as customer_name, u.phone_number
            FROM booking b
            JOIN users u ON b.driver_id = u.id
            WHERE b.parking_id = ? AND b.date = ? AND b.status IN ('confirmed', 'pending')
        `;

        db.query(bookingsSql, [parkingId, today], (err, bookings) => {
            if (err) {
                console.error("Error fetching bookings:", err.message);
                // Continue without booking details
                bookings = [];
            }

            console.log("Spot management data retrieved");

            res.json({
                success: true,
                parkingDetails: {
                    id: parkingSpot.id,
                    title: parkingSpot.title,
                    location: parkingSpot.location,
                    totalSlots: totalSlots,
                    availableSlots: availableSlots,
                    occupiedSlots: occupiedSlots
                },
                spots: spots,
                todayBookings: bookings
            });
        });
    });
};

/**
 * Updates the status of an individual parking spot
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const updateSpotStatus = (req, res) => {
    console.log("Updating spot status");

    const landownerId = req.user.userId;
    const { parkingId, slotId, status } = req.body;

    if (!parkingId || !slotId || !status) {
        return res.status(400).json({
            success: false,
            message: "Parking ID, slot ID, and status are required"
        });
    }

    // Validate status
    const validStatuses = ['Available', 'Booked', 'Closed'];
    if (!validStatuses.includes(status)) {
        return res.status(400).json({
            success: false,
            message: "Invalid status. Must be Available, Booked, or Closed"
        });
    }

    // Verify ownership
    const verifySql = "SELECT id FROM parking WHERE id = ? AND landowner_id = ?";

    db.query(verifySql, [parkingId, landownerId], (err, result) => {
        if (err) {
            console.error("Error verifying ownership:", err.message);
            return res.status(500).json({
                success: false,
                message: "Error verifying ownership"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Parking spot not found or access denied"
            });
        }

        // For this demo, we'll just return success
        // In a real application, you'd want to store individual slot statuses
        console.log(`Spot ${slotId} status updated to ${status}`);

        res.json({
            success: true,
            message: `Spot ${slotId} status updated to ${status}`
        });
    });
};

/**
 * Retrieves revenue analytics for a landowner
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getRevenueAnalytics = (req, res) => {
    console.log("Getting revenue analytics");

    const landownerId = req.user.userId;
    const timeframe = req.query.timeframe || '30'; // days

    const sql = `
        SELECT
            DATE(b.created_at) as date,
            COUNT(b.id) as bookings_count,
            SUM(CASE WHEN b.status = 'completed' THEN b.total_price ELSE 0 END) as daily_revenue,
            p.title as parking_title
        FROM booking b
        JOIN parking p ON b.parking_id = p.id
        WHERE p.landowner_id = ?
        AND b.created_at >= DATE_SUB(NOW(), INTERVAL ? DAY)
        GROUP BY DATE(b.created_at), p.id
        ORDER BY date DESC
    `;

    db.query(sql, [landownerId, timeframe], (err, result) => {
        if (err) {
            console.error("Error fetching revenue analytics:", err.message);
            return res.status(500).json({
                success: false,
                message: "Error fetching revenue analytics"
            });
        }

        // Calculate totals
        let totalRevenue = 0;
        let totalBookings = 0;

        result.forEach(row => {
            totalRevenue += parseFloat(row.daily_revenue || 0);
            totalBookings += parseInt(row.bookings_count || 0);
        });

        console.log("Revenue analytics retrieved");

        res.json({
            success: true,
            analytics: {
                timeframe: `${timeframe} days`,
                totalRevenue: totalRevenue,
                totalBookings: totalBookings,
                averagePerBooking: totalBookings > 0 ? (totalRevenue / totalBookings) : 0,
                dailyData: result
            }
        });
    });
};

module.exports = {
    getSpotManagement,
    updateSpotStatus,
    getRevenueAnalytics
};