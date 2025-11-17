const db = require('../Config/db');

/**
 * Gets approved and rejected landowner details for municipal council management
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getLandownerDetails = (req, res) => {
    // Get approved landowners (those with active parking spots)
    const approvedSql = `
        SELECT DISTINCT
            u.id,
            u.full_name as name,
            u.email,
            u.phone_number as phone,
            u.created_at as registration_date,
            COUNT(p.id) as total_spots,
            SUM(p.total_slots) as total_slots,
            GROUP_CONCAT(DISTINCT p.location) as locations
        FROM users u
        JOIN parking p ON u.id = p.landowner_id
        WHERE u.user_type = 'landowner'
        AND p.status = 'active'
        GROUP BY u.id, u.full_name, u.email, u.phone_number, u.created_at
        ORDER BY u.created_at DESC
    `;

    // Get rejected landowners (those with cancelled bookings/reservations)
    const rejectedSql = `
        SELECT DISTINCT
            u.id,
            u.full_name as name,
            u.email,
            u.phone_number as phone,
            u.created_at as registration_date,
            COUNT(DISTINCT p.id) as total_spots,
            SUM(DISTINCT p.total_slots) as total_slots,
            GROUP_CONCAT(DISTINCT p.location) as locations,
            GROUP_CONCAT(DISTINCT 'Cancelled reservation') as rejection_reasons
        FROM users u
        JOIN parking p ON u.id = p.landowner_id
        JOIN booking b ON p.id = b.parking_id
        WHERE u.user_type = 'landowner'
        AND b.status = 'cancelled'
        GROUP BY u.id, u.full_name, u.email, u.phone_number, u.created_at
        ORDER BY u.created_at DESC
    `;

    // Execute both queries
    db.query(approvedSql, (err, approvedResults) => {
        if (err) {
            console.error("Error fetching approved landowners:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch approved landowners"
            });
        }

        db.query(rejectedSql, (err, rejectedResults) => {
            if (err) {
                console.error("Error fetching rejected landowners:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to fetch rejected landowners"
                });
            }

            // Format the results
            const approvedLandowners = approvedResults.map(landowner => ({
                id: landowner.id,
                name: landowner.name,
                email: landowner.email,
                phone: landowner.phone,
                registration_date: landowner.registration_date,
                total_spots: landowner.total_spots,
                total_slots: landowner.total_slots,
                locations: landowner.locations ? landowner.locations.split(',') : [],
                status: 'approved'
            }));

            const rejectedLandowners = rejectedResults.map(landowner => ({
                id: landowner.id,
                name: landowner.name,
                email: landowner.email,
                phone: landowner.phone,
                registration_date: landowner.registration_date,
                total_spots: landowner.total_spots,
                total_slots: landowner.total_slots,
                locations: landowner.locations ? landowner.locations.split(',') : [],
                rejection_reasons: landowner.rejection_reasons ? landowner.rejection_reasons.split(',') : [],
                status: 'rejected'
            }));

            res.json({
                success: true,
                data: {
                    approved: approvedLandowners,
                    rejected: rejectedLandowners
                }
            });
        });
    });
};

module.exports = {
    getLandownerDetails
};
