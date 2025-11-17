const db = require('../Config/db');
const bcrypt = require('bcryptjs');

/**
 * Retrieves user profile information
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getProfile = (req, res) => {
    console.log("Getting user profile");

    const userId = req.user.userId; // From JWT token

    const sql = "SELECT id, full_name, email, nic, phone_number, user_type, created_at FROM users WHERE id = ?";

    db.query(sql, [userId], (err, result) => {
        if (err) {
            console.error("Error fetching profile:", err.message);
            return res.status(500).json({
                success: false,
                message: "Error fetching profile data"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "User not found"
            });
        }

        console.log("Profile retrieved successfully");

        res.json({
            success: true,
            user: result[0]
        });
    });
};

/**
 * Updates user profile information
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const updateProfile = (req, res) => {
    console.log("Updating user profile");

    const userId = req.user.userId;
    const { full_name, email, phone_number, nic } = req.body;

    // Validate required fields
    if (!full_name || !email || !phone_number || !nic) {
        return res.status(400).json({
            success: false,
            message: "All fields are required"
        });
    }

    // Check if email or NIC is already taken by another user
    const checkSql = "SELECT id FROM users WHERE (email = ? OR nic = ?) AND id != ?";

    db.query(checkSql, [email, nic, userId], (err, result) => {
        if (err) {
            console.error("Error checking duplicate data:", err.message);
            return res.status(500).json({
                success: false,
                message: "Error validating data"
            });
        }

        if (result.length > 0) {
            return res.status(409).json({
                success: false,
                message: "Email or NIC already exists"
            });
        }

        // Update profile
        const updateSql = `
            UPDATE users
            SET full_name = ?, email = ?, phone_number = ?, nic = ?, updated_at = CURRENT_TIMESTAMP
            WHERE id = ?
        `;

        db.query(updateSql, [full_name, email, phone_number, nic, userId], (err, result) => {
            if (err) {
                console.error("Error updating profile:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Error updating profile"
                });
            }

            if (result.affectedRows === 0) {
                return res.status(404).json({
                    success: false,
                    message: "User not found"
                });
            }

            console.log("Profile updated successfully");

            res.json({
                success: true,
                message: "Profile updated successfully"
            });
        });
    });
};

/**
 * Changes user password after validation
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const changePassword = (req, res) => {
    console.log("Changing user password");

    const userId = req.user.userId;
    const { currentPassword, newPassword } = req.body;

    // Validate required fields
    if (!currentPassword || !newPassword) {
        return res.status(400).json({
            success: false,
            message: "Current password and new password are required"
        });
    }

    // Validate new password length
    if (newPassword.length < 6) {
        return res.status(400).json({
            success: false,
            message: "New password must be at least 6 characters long"
        });
    }

    // Get current password hash
    const getUserSql = "SELECT password FROM users WHERE id = ?";

    db.query(getUserSql, [userId], (err, result) => {
        if (err) {
            console.error("Error fetching user:", err.message);
            return res.status(500).json({
                success: false,
                message: "Error processing request"
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: "User not found"
            });
        }

        const currentHashedPassword = result[0].password;

        // Verify current password
        bcrypt.compare(currentPassword, currentHashedPassword, (err, isMatch) => {
            if (err) {
                console.error("Error comparing passwords:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Error processing request"
                });
            }

            if (!isMatch) {
                return res.status(400).json({
                    success: false,
                    message: "Current password is incorrect"
                });
            }

            // Hash new password
            const saltRounds = 10;
            bcrypt.hash(newPassword, saltRounds, (err, hashedNewPassword) => {
                if (err) {
                    console.error("Error hashing new password:", err.message);
                    return res.status(500).json({
                        success: false,
                        message: "Error processing request"
                    });
                }

                // Update password
                const updateSql = `
                    UPDATE users
                    SET password = ?, updated_at = CURRENT_TIMESTAMP
                    WHERE id = ?
                `;

                db.query(updateSql, [hashedNewPassword, userId], (err, result) => {
                    if (err) {
                        console.error("Error updating password:", err.message);
                        return res.status(500).json({
                            success: false,
                            message: "Error updating password"
                        });
                    }

                    console.log("Password changed successfully");

                    res.json({
                        success: true,
                        message: "Password changed successfully"
                    });
                });
            });
        });
    });
};

/**
 * Retrieves user statistics based on user type
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getUserStats = (req, res) => {
    console.log("Getting user statistics");

    const userId = req.user.userId;
    const userType = req.user.userType;

    if (userType === 'landowner') {
        // Get landowner-specific stats
        const statsSql = `
            SELECT
                COUNT(p.id) as total_properties,
                SUM(p.total_slots) as total_slots,
                COUNT(b.id) as total_bookings,
                SUM(CASE WHEN b.status = 'completed' THEN b.total_price ELSE 0 END) as total_earnings
            FROM parking p
            LEFT JOIN booking b ON p.id = b.parking_id
            WHERE p.landowner_id = ?
        `;

        db.query(statsSql, [userId], (err, result) => {
            if (err) {
                console.error("Error fetching stats:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Error fetching statistics"
                });
            }

            const stats = result[0];
            console.log("Statistics retrieved successfully");

            res.json({
                success: true,
                stats: {
                    totalProperties: stats.total_properties || 0,
                    totalSlots: stats.total_slots || 0,
                    totalBookings: stats.total_bookings || 0,
                    totalEarnings: parseFloat(stats.total_earnings || 0)
                }
            });
        });
    } else {
        // For drivers or other user types
        res.json({
            success: true,
            stats: {
                message: "Statistics not available for this user type"
            }
        });
    }
};

module.exports = {
    getProfile,
    updateProfile,
    changePassword,
    getUserStats
};