const db = require('../Config/db');
const emailService = require('../utils/emailService');

/**
 * Validates booking creation input
 * @param {Object} bookingData - Booking data from request body
 * @returns {Object} Validation result with success and message
 */
const validateBookingInput = (bookingData) => {
    const { driver_id, parking_id, slot_number, date, start_time, end_time, total_price } = bookingData;

    if (!driver_id || !parking_id || !slot_number || !date || !start_time || !end_time || !total_price) {
        return { success: false, message: "All fields are required to create a booking" };
    }

    // Validate data types and ranges
    if (isNaN(total_price) || total_price <= 0) {
        return { success: false, message: "Invalid total price" };
    }

    if (isNaN(driver_id) || isNaN(parking_id)) {
        return { success: false, message: "Invalid driver or parking ID" };
    }

    return { success: true };
};

/**
 * Updates available slots count for a parking location
 * @param {number} parkingId - Parking location ID
 * @returns {Promise<boolean>} Success status
 */
const updateAvailableSlots = async (parkingId) => {
    return new Promise((resolve) => {
        db.query("UPDATE parking SET available_slots = available_slots - 1 WHERE id = ?", [parkingId], (err) => {
            if (err) {
                console.error("Warning: Could not update available slots:", err.message);
                resolve(false);
            } else {
                resolve(true);
            }
        });
    });
};

/**
 * Sends booking notification email to landowner
 * @param {number} bookingId - Booking ID
 * @param {number} parkingId - Parking spot ID
 * @param {number} driverId - Driver ID
 */
const sendBookingNotificationEmail = async (bookingId, parkingId, driverId) => {
    try {
        // Get booking details with landowner and driver information
        const sql = `
            SELECT
                b.id, b.slot_number, b.date, b.start_time, b.end_time, b.total_price,
                p.title as parking_title, p.location, p.price_per_hour,
                u.full_name as driver_name, u.phone_number as driver_phone, u.email as driver_email,
                l.email as landowner_email, l.full_name as landowner_name
            FROM booking b
            JOIN parking p ON b.parking_id = p.id
            JOIN users u ON b.driver_id = u.id
            JOIN users l ON p.landowner_id = l.id
            WHERE b.id = ?
        `;

        db.query(sql, [bookingId], async (err, result) => {
            if (err) {
                console.error("Error fetching booking details for email:", err.message);
                return;
            }

            if (result.length === 0) {
                console.error("Booking details not found for email notification");
                return;
            }

            const booking = result[0];

            // Send email to landowner
            const subject = `New Booking for Your Parking Spot "${booking.parking_title}"`;
            const html = `
                <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
                    <h2 style="color: #28a745;">New Parking Booking!</h2>
                    <p>Dear ${booking.landowner_name},</p>
                    <p>Great news! A driver has booked a parking spot at your location.</p>

                    <div style="background-color: #f8f9fa; padding: 20px; border-radius: 5px; margin: 20px 0;">
                        <h3 style="margin-top: 0; color: #333;">Booking Details:</h3>
                        <p><strong>Parking Spot:</strong> ${booking.parking_title}</p>
                        <p><strong>Location:</strong> ${booking.location}</p>
                        <p><strong>Slot Number:</strong> ${booking.slot_number}</p>
                        <p><strong>Date:</strong> ${booking.date}</p>
                        <p><strong>Time:</strong> ${booking.start_time} - ${booking.end_time}</p>
                        <p><strong>Total Amount:</strong> Rs. ${booking.total_price}</p>

                        <h4 style="margin-top: 20px; color: #333;">Driver Information:</h4>
                        <p><strong>Name:</strong> ${booking.driver_name}</p>
                        <p><strong>Phone:</strong> ${booking.driver_phone}</p>
                        <p><strong>Email:</strong> ${booking.driver_email}</p>
                    </div>

                    <p>Please ensure the parking spot is available and ready for the driver. You can manage this booking through your landowner dashboard.</p>

                    <br>
                    <p>Best regards,<br>The JustPark.lk Team</p>
                </div>
            `;

            try {
                await emailService.sendEmail(booking.landowner_email, subject, html);
                console.log(`✅ Booking notification email sent successfully to ${booking.landowner_email}`);
            } catch (emailError) {
                console.error('❌ Failed to send booking notification email:', emailError);
            }
        });
    } catch (error) {
        console.error('❌ Error in sendBookingNotificationEmail:', error);
    }
};

/**
 * Creates a new booking
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const createBooking = async (req, res) => {
    try {
        console.log("📝 Creating booking with data:", req.body);

        // Validate input
        const validation = validateBookingInput(req.body);
        if (!validation.success) {
            console.log("❌ Validation failed:", validation.message);
            return res.status(400).json({
                success: false,
                message: validation.message
            });
        }

        const { driver_id, parking_id, slot_number, date, start_time, end_time, total_price } = req.body;
        console.log("✅ Validation passed. Inserting booking:", { driver_id, parking_id, slot_number, date, start_time, end_time, total_price });

        // Insert booking into database
        const sql = "INSERT INTO booking (driver_id, parking_id, slot_number, date, start_time, end_time, total_price, status) VALUES (?,?,?,?,?,?,?, 'pending')";

        db.query(sql, [driver_id, parking_id, slot_number, date, start_time, end_time, total_price], async (err, result) => {
            if (err) {
                console.error("❌ Database error creating booking:", err.message);
                console.error("❌ SQL Error details:", err);
                return res.status(500).json({
                    success: false,
                    message: "Failed to create booking",
                    details: err.message
                });
            }

            console.log("✅ Booking created successfully with ID:", result.insertId);

            // Update available slots (non-blocking)
            updateAvailableSlots(parking_id);

            // Send email notification to landowner (non-blocking)
            sendBookingNotificationEmail(result.insertId, parking_id, driver_id);

            res.json({
                success: true,
                bookingId: result.insertId,
                message: "Booking created successfully"
            });
        });
    } catch (error) {
        console.error('❌ Booking creation error:', error);
        res.status(500).json({
            success: false,
            message: "Internal server error"
        });
    }
};

/**
 * Retrieves booking details by ID
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getBooking = (req, res) => {
    const bookingId = req.params.bookingId;

    // Validate booking ID
    if (!bookingId || isNaN(bookingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid booking ID is required"
        });
    }

    const sql = `
        SELECT b.*, p.location, p.title as parking_name
        FROM booking b
        LEFT JOIN parking p ON b.parking_id = p.id
        WHERE b.id = ?
    `;

    db.query(sql, [bookingId], (err, result) => {
        if (err) {
            console.error("Error fetching booking:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch booking details"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Booking not found"
            });
        }

        res.json({
            success: true,
            data: result[0]
        });
    });
};

/**
 * Updates the status of an existing booking
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const updateBookingStatus = (req, res) => {
    const bookingId = req.params.bookingId;
    const { status } = req.body;

    // Validate required fields
    if (!bookingId || isNaN(bookingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid booking ID is required"
        });
    }

    if (!status) {
        return res.status(400).json({
            success: false,
            message: "Status is required to update booking"
        });
    }

    // Validate status values
    const validStatuses = ['pending', 'confirmed', 'cancelled', 'completed'];
    if (!validStatuses.includes(status)) {
        return res.status(400).json({
            success: false,
            message: "Invalid status value"
        });
    }

    const sql = "UPDATE booking SET status = ? WHERE id = ?";

    db.query(sql, [status, bookingId], (err, result) => {
        if (err) {
            console.error("Error updating booking:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to update booking status"
            });
        }

        if (result.affectedRows === 0) {
            return res.status(404).json({
                success: false,
                message: "Booking not found"
            });
        }

        res.json({
            success: true,
            message: "Booking status updated successfully"
        });
    });
};

/**
 * Cancels a booking for the authenticated driver
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const cancelBooking = (req, res) => {
    const bookingId = req.params.bookingId;
    const driverId = req.user.userId;

    // Validate booking ID
    if (!bookingId || isNaN(bookingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid booking ID is required"
        });
    }

    // First check if the booking belongs to the driver and is cancellable
    const checkSql = `
        SELECT b.*, p.landowner_id
        FROM booking b
        JOIN parking p ON b.parking_id = p.id
        WHERE b.id = ? AND b.driver_id = ?
    `;

    db.query(checkSql, [bookingId, driverId], (err, result) => {
        if (err) {
            console.error("Error checking booking:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to check booking"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Booking not found or doesn't belong to you"
            });
        }

        const booking = result[0];

        // Check if booking can be cancelled (not already completed or cancelled)
        if (booking.status === 'completed' || booking.status === 'cancelled') {
            return res.status(400).json({
                success: false,
                message: "Booking cannot be cancelled"
            });
        }

        // Update booking status to cancelled
        const updateSql = "UPDATE booking SET status = 'cancelled' WHERE id = ?";
        db.query(updateSql, [bookingId], (err, updateResult) => {
            if (err) {
                console.error("Error cancelling booking:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to cancel booking"
                });
            }

            // Update available slots (increment)
            const slotUpdateSql = "UPDATE parking SET available_slots = LEAST(total_slots, available_slots + 1) WHERE id = ?";
            db.query(slotUpdateSql, [booking.parking_id], (err) => {
                if (err) {
                    console.error("Warning: Could not update available slots:", err.message);
                }
            });

            // Emit socket event to notify landowner
            const io = require('../utils/socket').getIO();
            if (io) {
                io.emit('bookingCancelled', {
                    bookingId: bookingId,
                    landownerId: booking.landowner_id,
                    driverId: driverId,
                    parkingId: booking.parking_id,
                    message: 'A booking has been cancelled by the driver'
                });
            }

            res.json({
                success: true,
                message: "Booking cancelled successfully"
            });
        });
    });
};

/**
 * Extends an existing booking by adding hours
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const extendBooking = (req, res) => {
    const bookingId = req.params.bookingId;
    const { additionalHours } = req.body;
    const driverId = req.user.userId;

    // Validate booking ID
    if (!bookingId || isNaN(bookingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid booking ID is required"
        });
    }

    // Validate additional hours
    if (!additionalHours || isNaN(additionalHours) || additionalHours <= 0 || additionalHours > 24) {
        return res.status(400).json({
            success: false,
            message: "Valid additional hours (1-24) are required"
        });
    }

    // First check if the booking belongs to the driver and is active
    const checkSql = `
        SELECT b.*, p.price_per_hour, p.landowner_id
        FROM booking b
        JOIN parking p ON b.parking_id = p.id
        WHERE b.id = ? AND b.driver_id = ?
    `;

    db.query(checkSql, [bookingId, driverId], (err, result) => {
        if (err) {
            console.error("Error checking booking:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to check booking"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Booking not found or doesn't belong to you"
            });
        }

        const booking = result[0];

        // Check if booking can be extended (active and not completed/cancelled)
        if (booking.status === 'completed' || booking.status === 'cancelled') {
            return res.status(400).json({
                success: false,
                message: "Booking cannot be extended"
            });
        }

        // Calculate new end time and additional cost
        const currentEndTime = new Date(`${booking.date} ${booking.end_time}`);
        const newEndTime = new Date(currentEndTime.getTime() + (additionalHours * 60 * 60 * 1000));
        const additionalCost = additionalHours * booking.price_per_hour;
        const newTotalPrice = booking.total_price + additionalCost;

        // Format new end time
        const newEndTimeStr = newEndTime.toTimeString().slice(0, 5); // HH:MM format

        // Update booking
        const updateSql = "UPDATE booking SET end_time = ?, total_price = ? WHERE id = ?";
        db.query(updateSql, [newEndTimeStr, newTotalPrice, bookingId], (err, updateResult) => {
            if (err) {
                console.error("Error extending booking:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to extend booking"
                });
            }

            // Emit socket event to notify landowner
            const io = require('../utils/socket').getIO();
            if (io) {
                io.emit('bookingExtended', {
                    bookingId: bookingId,
                    landownerId: booking.landowner_id,
                    driverId: driverId,
                    parkingId: booking.parking_id,
                    additionalHours: additionalHours,
                    additionalCost: additionalCost,
                    newEndTime: newEndTimeStr,
                    newTotalPrice: newTotalPrice,
                    message: 'A booking has been extended by the driver'
                });
            }

            res.json({
                success: true,
                message: "Booking extended successfully",
                data: {
                    newEndTime: newEndTimeStr,
                    additionalCost: additionalCost,
                    newTotalPrice: newTotalPrice
                }
            });
        });
    });
};

module.exports = {
    createBooking,
    getBooking,
    updateBookingStatus,
    cancelBooking,
    extendBooking
};
