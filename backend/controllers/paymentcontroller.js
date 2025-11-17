
const db = require('../Config/db');

/**
 * Validates payment input data
 * @param {Object} paymentData - Payment data from request body
 * @returns {Object} Validation result with success and message
 */
const validatePaymentInput = (paymentData) => {
    const { booking_id, amount, method, cardNumber, cvv, phone, carNumberPlate } = paymentData;

    if (!booking_id || !amount || !method) {
        return { success: false, message: "Booking ID, amount, and payment method are required" };
    }

    // Validate card details if card payment
    if (method === 'card') {
        if (!cardNumber || !/^\d{12,19}$/.test(cardNumber)) {
            return { success: false, message: "Valid card number (12-19 digits) is required" };
        }
        if (!cvv || !/^\d{3}$/.test(cvv)) {
            return { success: false, message: "Valid 3-digit CVV is required" };
        }
    }

    // Validate phone number
    if (!phone || !phone.startsWith('+94') || !/^\+94\d{9}$/.test(phone)) {
        return { success: false, message: "Phone number must start with +94 and contain exactly 9 digits after" };
    }

    // Validate car number plate
    if (!carNumberPlate || !/^[A-Z]{3}\d{4}$/.test(carNumberPlate)) {
        return { success: false, message: "Car number plate must be 3 capital letters followed by 4 numbers (e.g., ABC1234)" };
    }

    return { success: true };
};

/**
 * Confirms a payment and updates booking status
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const confirmPayment = (req, res) => {
    console.log("Processing payment confirmation");

    // Validate input
    const validation = validatePaymentInput(req.body);
    if (!validation.success) {
        return res.status(400).json({
            success: false,
            message: validation.message
        });
    }

    const { booking_id, amount, method } = req.body;

    // Insert payment record
    const sql = "INSERT INTO payment (booking_id, amount, method, status) VALUES (?,?,?, 'success')";

    db.query(sql, [booking_id, amount, method], (err, result) => {
        if (err) {
            console.error("Error processing payment:", err.message);
            return res.status(500).json({
                success: false,
                message: "Database error occurred while processing payment"
            });
        }

        console.log("Payment processed successfully");

        // Update booking status to confirmed
        db.query("UPDATE booking SET status = 'confirmed' WHERE id = ?", [booking_id], (err) => {
            if (err) {
                console.error("Warning: Could not update booking status:", err.message);
            }
        });

        res.json({
            success: true,
            paymentId: result.insertId,
            message: "Payment processed successfully"
        });
    });
};

// Process payment (alternative method name)
const processPayment = (req, res) => {
    console.log("💳 Processing new payment");

    // Validate input using the comprehensive validation function
    const validation = validatePaymentInput(req.body);
    if (!validation.success) {
        return res.status(400).json({
            success: false,
            message: validation.message
        });
    }

    const { booking_id, amount, method } = req.body;

    // Insert payment record
    const sql = "INSERT INTO payment (booking_id, amount, method, status) VALUES (?,?,?, 'success')";

    db.query(sql, [booking_id, amount, method], (err, result) => {
        if (err) {
            console.error("❌ Error processing payment:", err);
            return res.status(500).json({
                success: false,
                error: err.message
            });
        }

        console.log("✅ Payment processed successfully");

        // Update booking status
        db.query("UPDATE booking SET status = 'confirmed' WHERE id = ?", [booking_id], (err) => {
            if (err) {
                console.error("⚠️ Warning: Could not update booking status:", err);
            }
        });

        res.json({
            success: true,
            paymentId: result.insertId,
            bookingId: booking_id,
            amount: amount,
            method: method,
            message: "Payment processed successfully"
        });
    });
};

// Get payment details
const getPayment = (req, res) => {
    console.log("📄 Getting payment details");
    
    const paymentId = req.params.paymentId;
    
    // Validate payment ID
    if (!paymentId) {
        return res.status(400).json({
            success: false,
            message: "Payment ID is required"
        });
    }

    const sql = `
        SELECT p.*, b.driver_id, b.parking_id, b.slot_number 
        FROM payment p 
        LEFT JOIN booking b ON p.booking_id = b.id 
        WHERE p.id = ?
    `;
    
    db.query(sql, [paymentId], (err, result) => {
        if (err) {
            console.error("❌ Error fetching payment:", err);
            return res.status(500).json({ 
                success: false,
                error: "Database error occurred while fetching payment",
                details: err.message 
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Payment not found"
            });
        }

        console.log("✅ Payment details found");
        res.json({
            success: true,
            data: result[0]
        });
    });
};

// Get payment by booking ID
const getPaymentByBooking = (req, res) => {
    console.log("🔍 Getting payment by booking ID");
    
    const bookingId = req.params.bookingId;
    
    // Validate booking ID
    if (!bookingId) {
        return res.status(400).json({
            success: false,
            message: "Booking ID is required"
        });
    }

    const sql = "SELECT * FROM payment WHERE booking_id = ?";
    
    db.query(sql, [bookingId], (err, result) => {
        if (err) {
            console.error("❌ Error fetching payment:", err);
            return res.status(500).json({ 
                success: false,
                error: "Database error occurred while fetching payment by booking ID",
                details: err.message 
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Payment not found for this booking"
            });
        }

        console.log("✅ Payment found for booking");
        res.json({
            success: true,
            data: result[0]
        });
    });
};

module.exports = {
    confirmPayment,
    processPayment,
    getPayment,
    getPaymentByBooking
};