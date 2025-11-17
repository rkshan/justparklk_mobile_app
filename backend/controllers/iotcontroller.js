const db = require('../Config/db');
const { broadcastSlotUpdate } = require('../utils/socket');

/**
 * Updates individual slot status from IoT device
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const updateSlotFromIoT = (req, res) => {
    const { parkingId, slotNumber, status } = req.body;

    // Validate input
    if (!parkingId || isNaN(parkingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid parking ID is required"
        });
    }

    if (!slotNumber || isNaN(slotNumber)) {
        return res.status(400).json({
            success: false,
            message: "Valid slot number is required"
        });
    }

    if (!status || !['available', 'occupied'].includes(status)) {
        return res.status(400).json({
            success: false,
            message: "Status must be 'available' or 'occupied'"
        });
    }

    // First, verify parking spot exists and is active
    const verifySql = "SELECT id, total_slots, available_slots FROM parking WHERE id = ? AND status = 'active'";

    db.query(verifySql, [parkingId], (err, result) => {
        if (err) {
            console.error("Error verifying parking spot:", err.message);
            return res.status(500).json({
                success: false,
                message: "Database error"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Parking spot not found or not active"
            });
        }

        const parkingSpot = result[0];

        // Validate slot number is within range
        if (slotNumber > parkingSpot.total_slots) {
            return res.status(400).json({
                success: false,
                message: `Slot number exceeds total slots (${parkingSpot.total_slots})`
            });
        }

        // Update available slots based on status change
        let updateSql;
        if (status === 'occupied') {
            // Slot became occupied - decrease available slots
            updateSql = `
                UPDATE parking
                SET available_slots = GREATEST(0, available_slots - 1),
                    updated_at = CURRENT_TIMESTAMP
                WHERE id = ? AND available_slots > 0
            `;
        } else {
            // Slot became available - increase available slots
            updateSql = `
                UPDATE parking
                SET available_slots = LEAST(total_slots, available_slots + 1),
                    updated_at = CURRENT_TIMESTAMP
                WHERE id = ? AND available_slots < total_slots
            `;
        }

        db.query(updateSql, [parkingId], (err, updateResult) => {
            if (err) {
                console.error("Error updating slot status:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to update slot status"
                });
            }

            // Log the slot status change
            const logSql = `
                INSERT INTO slot_status_log (parking_id, slot_number, status, timestamp)
                VALUES (?, ?, ?, NOW())
            `;

            db.query(logSql, [parkingId, slotNumber, status], (err) => {
                if (err) {
                    console.error("Warning: Could not log slot status:", err.message);
                }
            });

            // Get updated parking info
            db.query(verifySql, [parkingId], (err, updatedResult) => {
                if (err) {
                    return res.json({
                        success: true,
                        message: "Slot status updated"
                    });
                }

                const updated = updatedResult[0];

                // Broadcast real-time update to connected clients
                broadcastSlotUpdate(parkingId, {
                    slotNumber: slotNumber,
                    status: status,
                    availableSlots: updated.available_slots,
                    totalSlots: updated.total_slots,
                    occupiedSlots: updated.total_slots - updated.available_slots
                });

                res.json({
                    success: true,
                    message: `Slot ${slotNumber} status updated to ${status}`,
                    data: {
                        parkingId: parkingId,
                        slotNumber: slotNumber,
                        status: status,
                        availableSlots: updated.available_slots,
                        totalSlots: updated.total_slots,
                        occupiedSlots: updated.total_slots - updated.available_slots
                    }
                });
            });
        });
    });
};

/**
 * Gets current status of all slots for a parking spot
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getSlotStatus = (req, res) => {
    const parkingId = req.params.parkingId;

    if (!parkingId || isNaN(parkingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid parking ID is required"
        });
    }

    const sql = `
        SELECT id, title, location, total_slots, available_slots,
               (total_slots - available_slots) as occupied_slots
        FROM parking
        WHERE id = ? AND status = 'active'
    `;

    db.query(sql, [parkingId], (err, result) => {
        if (err) {
            console.error("Error fetching slot status:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch slot status"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Parking spot not found"
            });
        }

        res.json({
            success: true,
            data: result[0]
        });
    });
};

/**
 * Gets slot history logs
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getSlotHistory = (req, res) => {
    const parkingId = req.params.parkingId;
    const limit = req.query.limit || 50;

    if (!parkingId || isNaN(parkingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid parking ID is required"
        });
    }

    const sql = `
        SELECT slot_number, status, timestamp
        FROM slot_status_log
        WHERE parking_id = ?
        ORDER BY timestamp DESC
        LIMIT ?
    `;

    db.query(sql, [parkingId, parseInt(limit)], (err, results) => {
        if (err) {
            console.error("Error fetching slot history:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch slot history"
            });
        }

        res.json({
            success: true,
            history: results
        });
    });
};

module.exports = {
    updateSlotFromIoT,
    getSlotStatus,
    getSlotHistory
};
