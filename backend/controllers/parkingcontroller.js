const db = require('../Config/db');

/**
 * Validates parking search input
 * @param {Object} searchParams - Search parameters from query
 * @returns {Object} Validation result with success and message
 */
const validateSearchInput = (searchParams) => {
    const { area } = searchParams;

    if (!area || area.trim().length === 0) {
        return { success: false, message: "Area parameter is required for search" };
    }

    if (area.length < 2) {
        return { success: false, message: "Area must be at least 2 characters long" };
    }

    return { success: true };
};

/**
 * Searches for available parking spaces in a specific area
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const searchParking = (req, res) => {
    const validation = validateSearchInput(req.query);

    if (!validation.success) {
        return res.status(400).json({
            success: false,
            message: validation.message
        });
    }

    const { area, date, fromTime, toTime } = req.query;

    // Filter: location contains area, available slots > 0, and status = active
    const sql = "SELECT id, title, location, latitude, longitude, available_slots, total_slots, price_per_hour, contact_name, contact_number, status FROM parking WHERE location LIKE ? AND available_slots > 0 AND status = 'active'";

    db.query(sql, [`%${area}%`], (err, results) => {
        if (err) {
            console.error("Error searching parking:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to search parking spaces"
            });
        }

        res.json({
            success: true,
            data: results,
            count: results.length,
            searchParams: {
                area,
                date,
                fromTime,
                toTime
            }
        });
    });
};

/**
 * Retrieves all active parking spaces ordered by location
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getAllParking = (req, res) => {
    const sql = "SELECT * FROM parking WHERE status = 'active' ORDER BY location";

    db.query(sql, (err, results) => {
        if (err) {
            console.error("Error fetching parking:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch parking spaces"
            });
        }

        res.json({
            success: true,
            data: results,
            count: results.length
        });
    });
};

/**
 * Retrieves a specific active parking space by ID
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getParkingById = (req, res) => {
    const parkingId = req.params.parkingId;

    // Validate parking ID
    if (!parkingId || isNaN(parkingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid parking ID is required"
        });
    }

    const sql = "SELECT * FROM parking WHERE id = ? AND status = 'active'";

    db.query(sql, [parkingId], (err, results) => {
        if (err) {
            console.error("Error fetching parking:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch parking details"
            });
        }

        if (results.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Parking space not found or not available"
            });
        }

        res.json({
            success: true,
            data: results[0]
        });
    });
};

/**
 * Checks the availability of an active parking space
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const checkAvailability = (req, res) => {
    const { parking_id } = req.body;

    // Validate parking ID
    if (!parking_id || isNaN(parking_id)) {
        return res.status(400).json({
            success: false,
            message: "Valid parking ID is required"
        });
    }

    // Check availability for active parking spots only
    const sql = "SELECT available_slots FROM parking WHERE id = ? AND status = 'active'";

    db.query(sql, [parking_id], (err, results) => {
        if (err) {
            console.error("Error checking availability:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to check parking availability"
            });
        }

        if (results.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Parking space not found or not available"
            });
        }

        const availableSlots = results[0].available_slots;
        const isAvailable = availableSlots > 0;

        res.json({
            success: true,
            available: isAvailable,
            availableSlots: availableSlots,
            message: isAvailable ? "Parking is available" : "No slots available"
        });
    });
};

module.exports = {
    searchParking,
    getAllParking,
    getParkingById,
    checkAvailability
};