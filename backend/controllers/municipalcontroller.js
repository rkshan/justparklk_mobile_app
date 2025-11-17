const db = require('../Config/db');
const emailService = require('../utils/emailService');
const path = require('path');
const fs = require('fs');
const { supabaseAdmin } = require('../Config/supabase');

/**
 * Validates parking verification input
 * @param {Object} verificationData - Verification data from request body
 * @returns {Object} Validation result with success and message
 */
const validateVerificationInput = (verificationData) => {
    const { parkingId, action, adminComment } = verificationData;

    if (!parkingId || isNaN(parkingId)) {
        return { success: false, message: "Valid parking ID is required" };
    }

    if (!action || !['approve', 'reject'].includes(action)) {
        return { success: false, message: "Valid action (approve/reject) is required" };
    }

    return { success: true };
};

/**
 * Gets dashboard statistics for municipal council
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getDashboardStats = (req, res) => {
    // Get total parking spots
    const totalSpotsSql = "SELECT COUNT(*) as total FROM parking";

    // Get available spots
    const availableSpotsSql = "SELECT SUM(available_slots) as available FROM parking WHERE status = 'active'";

    // Get active reservations
    const activeReservationsSql = "SELECT COUNT(*) as active FROM booking WHERE status = 'confirmed'";

    // Get pending complaints (we'll use pending parking spots as complaints for now)
    const pendingComplaintsSql = "SELECT COUNT(*) as pending FROM parking WHERE status = 'pending'";

    // Execute all queries
    db.query(totalSpotsSql, (err, totalResult) => {
        if (err) {
            console.error("Error fetching total spots:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch dashboard statistics"
            });
        }

        db.query(availableSpotsSql, (err, availableResult) => {
            if (err) {
                console.error("Error fetching available spots:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to fetch dashboard statistics"
                });
            }

            db.query(activeReservationsSql, (err, reservationsResult) => {
                if (err) {
                    console.error("Error fetching reservations:", err.message);
                    return res.status(500).json({
                        success: false,
                        message: "Failed to fetch dashboard statistics"
                    });
                }

                db.query(pendingComplaintsSql, (err, complaintsResult) => {
                    if (err) {
                        console.error("Error fetching complaints:", err.message);
                        return res.status(500).json({
                            success: false,
                            message: "Failed to fetch dashboard statistics"
                        });
                    }

                    res.json({
                        success: true,
                        stats: {
                            totalSpots: totalResult[0].total || 0,
                            availableSpots: availableResult[0].available || 0,
                            activeReservations: reservationsResult[0].active || 0,
                            pendingComplaints: complaintsResult[0].pending || 0
                        }
                    });
                });
            });
        });
    });
};

/**
 * Gets all pending parking spots for verification from landowner submissions
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getPendingParkingSpots = (req, res) => {
    const sql = `
        SELECT p.*, u.email as owner_email, u.full_name as owner_name, u.phone_number as owner_phone
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.status = 'pending'
        ORDER BY p.created_at DESC
    `;

    db.query(sql, (err, results) => {
        if (err) {
            console.error("Error fetching pending parking spots:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch pending parking spots"
            });
        }

        // Always return vehicle_types as array
        const formattedResults = results.map(spot => {
            let vehicleTypes = [];
            if (Array.isArray(spot.vehicle_types)) {
                vehicleTypes = spot.vehicle_types;
            } else if (typeof spot.vehicle_types === 'string') {
                // If string, split by comma and trim
                vehicleTypes = spot.vehicle_types.split(',').map(s => s.trim());
            } else {
                vehicleTypes = [];
            }

            return {
                ...spot,
                vehicle_types: vehicleTypes,
                documents: {
                    proofOfOwnership: spot.proof_of_ownership_path,
                    approvalLetter: spot.approval_letter_path
                }
            };
        });

        res.json({
            success: true,
            pendingSpots: formattedResults,
            count: formattedResults.length
        });
    });
};

/**
 * Verifies (approves or rejects) a parking spot with email notifications
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const verifyParkingSpot = (req, res) => {
    const validation = validateVerificationInput(req.body);
    if (!validation.success) {
        return res.status(400).json({
            success: false,
            message: validation.message
        });
    }

    const { parkingId, action, adminComment } = req.body;

    // First, get the parking spot details and landowner info for email notification
    const getParkingSql = `
        SELECT p.*, u.email as landowner_email, u.full_name as landowner_name
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.id = ? AND p.status = 'pending'
    `;

    db.query(getParkingSql, [parkingId], (err, parkingResult) => {
        if (err) {
            console.error("Error fetching parking spot details:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch parking spot details"
            });
        }

        if (parkingResult.length === 0) {
            return res.status(404).json({
                success: false,
                message: "Parking spot not found or already verified"
            });
        }

        const parkingSpot = parkingResult[0];

        if (action === 'approve') {
            // Approve the parking spot
            const updateSql = `
                UPDATE parking
                SET status = 'active', admin_comment = ?, verified_at = CURRENT_TIMESTAMP,
                    available_slots = total_slots
                WHERE id = ? AND status = 'pending'
            `;

            db.query(updateSql, [adminComment, parkingId], (err, result) => {
                if (err) {
                    console.error("Error approving parking spot:", err.message);
                    return res.status(500).json({
                        success: false,
                        message: "Failed to approve parking spot"
                    });
                }

                // Send approval email notification
                sendApprovalEmail(parkingSpot.landowner_email, parkingSpot.title, parkingSpot.landowner_name);

                res.json({
                    success: true,
                    message: "Parking spot approved successfully",
                    status: 'active'
                });
            });
        } else {
            // Reject the parking spot by updating status
            const updateSql = `
                UPDATE parking
                SET status = 'rejected', admin_comment = ?, verified_at = CURRENT_TIMESTAMP
                WHERE id = ? AND status = 'pending'
            `;

            db.query(updateSql, [adminComment, parkingId], (err, result) => {
                if (err) {
                    console.error("Error rejecting parking spot:", err.message);
                    return res.status(500).json({
                        success: false,
                        message: "Failed to reject parking spot"
                    });
                }

                if (result.affectedRows === 0) {
                    return res.status(404).json({
                        success: false,
                        message: "Parking spot not found or already processed"
                    });
                }

                // Send rejection email notification
                sendRejectionEmail(parkingSpot.landowner_email, parkingSpot.title, parkingSpot.landowner_name, adminComment);

                res.json({
                    success: true,
                    message: "Parking spot rejected successfully",
                    status: 'rejected'
                });
            });
        }
    });
};

/**
 * Gets recent activities for municipal council dashboard
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getRecentActivities = (req, res) => {
    // Get recent parking spot verifications
    const activitiesSql = `
        SELECT
            'parking_verified' as type,
            p.title as title,
            p.status as status,
            p.verified_at as timestamp,
            u.full_name as user_name
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.verified_at IS NOT NULL
        ORDER BY p.verified_at DESC
        LIMIT 10
    `;

    db.query(activitiesSql, (err, results) => {
        if (err) {
            console.error("Error fetching recent activities:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch recent activities"
            });
        }

        // Format activities for display
        const formattedActivities = results.map(activity => ({
            action: `Parking spot "${activity.title}" ${activity.status}`,
            time: formatTimeAgo(activity.timestamp),
            user: activity.user_name
        }));

        res.json({
            success: true,
            activities: formattedActivities
        });
    });
};

/**
 * Helper function to format timestamp as "X hours ago"
 * @param {Date} timestamp - MySQL timestamp
 * @returns {string} Formatted time string
 */
const formatTimeAgo = (timestamp) => {
    const now = new Date();
    const time = new Date(timestamp);
    const diffInHours = Math.floor((now - time) / (1000 * 60 * 60));

    if (diffInHours < 1) {
        return 'Just now';
    } else if (diffInHours === 1) {
        return '1 hour ago';
    } else if (diffInHours < 24) {
        return `${diffInHours} hours ago`;
    } else {
        const diffInDays = Math.floor(diffInHours / 24);
        return `${diffInDays} day${diffInDays > 1 ? 's' : ''} ago`;
    }
};

/**
 * Gets dashboard statistics for municipal council from landowner data
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getDashboardStatsNew = (req, res) => {
    // Get total approved parking spots submitted by landowners
    const totalSpotsSql = `
        SELECT COUNT(*) as total
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.status = 'active' AND u.user_type = 'landowner'
    `;

    // Get total available slots from approved landowner parking spots
    const availableSpotsSql = `
        SELECT SUM(available_slots) as available
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.status = 'active' AND u.user_type = 'landowner'
    `;

    // Get active reservations for landowner parking spots
    const activeReservationsSql = `
        SELECT COUNT(*) as active
        FROM booking b
        JOIN parking p ON b.parking_id = p.id
        JOIN users u ON p.landowner_id = u.id
        WHERE b.status IN ('confirmed', 'pending')
        AND u.user_type = 'landowner'
    `;

    // Get pending parking spots submitted by landowners for approval
    const pendingComplaintsSql = `
        SELECT COUNT(*) as pending
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.status = 'pending' AND u.user_type = 'landowner'
    `;

    // Execute all queries
    db.query(totalSpotsSql, (err, totalResult) => {
        if (err) {
            console.error("Error fetching total spots:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch dashboard statistics"
            });
        }

        db.query(availableSpotsSql, (err, availableResult) => {
            if (err) {
                console.error("Error fetching available spots:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to fetch dashboard statistics"
                });
            }

            db.query(activeReservationsSql, (err, reservationsResult) => {
                if (err) {
                    console.error("Error fetching reservations:", err.message);
                    return res.status(500).json({
                        success: false,
                        message: "Failed to fetch dashboard statistics"
                    });
                }

                db.query(pendingComplaintsSql, (err, complaintsResult) => {
                    if (err) {
                        console.error("Error fetching pending submissions:", err.message);
                        return res.status(500).json({
                            success: false,
                            message: "Failed to fetch dashboard statistics"
                        });
                    }

                    res.json({
                        success: true,
                        stats: {
                            totalSpots: totalResult[0].total || 0,
                            availableSpots: availableResult[0].available || 0,
                            activeReservations: reservationsResult[0].active || 0,
                            pendingComplaints: complaintsResult[0].pending || 0
                        }
                    });
                });
            });
        });
    });
};

/**
 * Gets recent activities for municipal council dashboard from landowner data
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const getDashboardActivities = (req, res) => {
    // Get recent parking spot submissions from landowners
    const recentSpotsSql = `
        SELECT
            'New parking spot submitted' as action,
            CONCAT('Parking spot "', p.title, '" submitted by ', u.full_name) as description,
            p.created_at as timestamp
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.status = 'pending' AND u.user_type = 'landowner'
        ORDER BY p.created_at DESC
        LIMIT 5
    `;

    // Get recent approved spots by municipal council
    const approvedSpotsSql = `
        SELECT
            'Parking spot approved' as action,
            CONCAT('Parking spot "', p.title, '" approved by municipal council') as description,
            p.verified_at as timestamp
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.status = 'active' AND p.verified_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)
        AND u.user_type = 'landowner'
        ORDER BY p.verified_at DESC
        LIMIT 3
    `;

    // Get recent bookings for landowner parking spots
    const recentBookingsSql = `
        SELECT
            'New booking created' as action,
            CONCAT('Booking for parking spot "', p.title, '" created') as description,
            b.created_at as timestamp
        FROM booking b
        JOIN parking p ON b.parking_id = p.id
        JOIN users u ON p.landowner_id = u.id
        WHERE b.created_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)
        AND u.user_type = 'landowner'
        ORDER BY b.created_at DESC
        LIMIT 3
    `;

    // Get recent rejected parking spots
    const rejectedSpotsSql = `
        SELECT
            'Parking spot rejected' as action,
            CONCAT('Parking spot "', p.title, '" rejected by municipal council') as description,
            p.verified_at as timestamp
        FROM parking p
        JOIN users u ON p.landowner_id = u.id
        WHERE p.status = 'rejected' AND p.verified_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)
        AND u.user_type = 'landowner'
        ORDER BY p.verified_at DESC
        LIMIT 2
    `;

    // Execute all queries
    db.query(recentSpotsSql, (err, recentSpots) => {
        if (err) {
            console.error("Error fetching recent spots:", err.message);
            return res.status(500).json({
                success: false,
                message: "Failed to fetch dashboard activities"
            });
        }

        db.query(approvedSpotsSql, (err, approvedSpots) => {
            if (err) {
                console.error("Error fetching approved spots:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to fetch dashboard activities"
                });
            }

            db.query(recentBookingsSql, (err, recentBookings) => {
                if (err) {
                    console.error("Error fetching recent bookings:", err.message);
                    return res.status(500).json({
                        success: false,
                        message: "Failed to fetch dashboard activities"
                    });
                }

                db.query(rejectedSpotsSql, (err, rejectedSpots) => {
                    if (err) {
                        console.error("Error fetching rejected spots:", err.message);
                        return res.status(500).json({
                            success: false,
                            message: "Failed to fetch dashboard activities"
                        });
                    }

                    // Combine and sort all activities
                    const allActivities = [...recentSpots, ...approvedSpots, ...recentBookings, ...rejectedSpots]
                        .sort((a, b) => new Date(b.timestamp) - new Date(a.timestamp))
                        .slice(0, 10)
                        .map(activity => ({
                            action: activity.action,
                            time: new Date(activity.timestamp).toLocaleString()
                        }));

                    res.json({
                        success: true,
                        activities: allActivities
                    });
                });
            });
        });
    });
};

/**
 * Sends approval email notification to landowner
 * @param {string} email - Landowner's email address
 * @param {string} parkingTitle - Title of the approved parking spot
 * @param {string} landownerName - Name of the landowner
 */
const sendApprovalEmail = async (email, parkingTitle, landownerName) => {
    try {
        const subject = `Your Parking Spot "${parkingTitle}" Has Been Approved!`;
        const html = `
            <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
                <h2 style="color: #28a745;">Parking Spot Approved!</h2>
                <p>Dear ${landownerName},</p>
                <p>Great news! Your parking spot "<strong>${parkingTitle}</strong>" has been approved by the municipal council and is now live on the JustPark platform.</p>
                <p>Drivers can now view and book parking at your location. You will start receiving booking notifications and earnings from approved reservations.</p>
                <p>Thank you for contributing to our community parking network!</p>
                <br>
                <p>Best regards,<br>The JustPark Team</p>
            </div>
        `;

        await emailService.sendEmail(email, subject, html);
        console.log(`✅ Approval email sent successfully to ${email}`);
    } catch (error) {
        console.error('❌ Failed to send approval email:', error);
    }
};

/**
 * Downloads a document from Supabase storage
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
const downloadDocument = async (req, res) => {
    const { documentType, parkingId } = req.params;

    // Validate document type
    if (!['proofOfOwnership', 'approvalLetter'].includes(documentType)) {
        return res.status(400).json({
            success: false,
            message: "Invalid document type"
        });
    }

    // Validate parking ID
    if (!parkingId || isNaN(parkingId)) {
        return res.status(400).json({
            success: false,
            message: "Valid parking ID is required"
        });
    }

    try {
        // Get the document path from database
        const sql = `SELECT proof_of_ownership_path, approval_letter_path FROM parking WHERE id = ?`;
        db.query(sql, [parkingId], async (err, result) => {
            if (err) {
                console.error("Error fetching document path:", err.message);
                return res.status(500).json({
                    success: false,
                    message: "Failed to fetch document"
                });
            }

            if (result.length === 0) {
                return res.status(404).json({
                    success: false,
                    message: "Parking spot not found"
                });
            }

            const documentPath = documentType === 'proofOfOwnership'
                ? result[0].proof_of_ownership_path
                : result[0].approval_letter_path;

            if (!documentPath) {
                return res.status(404).json({
                    success: false,
                    message: "Document not found"
                });
            }

            // Extract filename from document path
            // Handle both full URLs and direct filenames
            let filename;
            if (documentPath.startsWith('http')) {
                // Extract filename from URL
                const url = new URL(documentPath);
                filename = path.basename(url.pathname);
            } else {
                filename = documentPath;
            }

            // Download file from Supabase
            const { data, error } = await supabaseAdmin.storage
                .from('pdf-files')
                .download(filename);

            if (error) {
                console.error("Error downloading from Supabase:", error);
                return res.status(500).json({
                    success: false,
                    message: "Failed to download document"
                });
            }

            // Set headers for download
            const mimeType = documentPath.includes('.pdf') ? 'application/pdf' :
                           documentPath.includes('.docx') ? 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' :
                           documentPath.includes('.doc') ? 'application/msword' :
                           'application/octet-stream';

            res.setHeader('Content-Type', mimeType);
            res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
            res.send(data);
        });
    } catch (error) {
        console.error("Error downloading document:", error);
        return res.status(500).json({
            success: false,
            message: "Failed to download document"
        });
    }
};

/**
 * Sends rejection email notification to landowner
 * @param {string} email - Landowner's email address
 * @param {string} parkingTitle - Title of the rejected parking spot
 * @param {string} landownerName - Name of the landowner
 * @param {string} adminComment - Comment from municipal council about rejection
 */
const sendRejectionEmail = async (email, parkingTitle, landownerName, adminComment) => {
    try {
        const subject = `Your Parking Spot "${parkingTitle}" Was Not Approved`;
        const html = `
            <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
                <h2 style="color: #dc3545;">Parking Spot Not Approved</h2>
                <p>Dear ${landownerName},</p>
                <p>Unfortunately, your parking spot "<strong>${parkingTitle}</strong>" was not approved by the municipal council.</p>
                <div style="background-color: #f8f9fa; padding: 15px; border-left: 4px solid #dc3545; margin: 20px 0;">
                    <strong>Reason for rejection:</strong><br>
                    ${adminComment}
                </div>
                <p>Please review the requirements and consider resubmitting with any necessary corrections. You can find the submission guidelines in your landowner dashboard.</p>
                <p>If you have questions about the rejection or need assistance, please contact our support team.</p>
                <br>
                <p>Best regards,<br>The JustPark Team</p>
            </div>
        `;

        await emailService.sendEmail(email, subject, html);
        console.log(`✅ Rejection email sent successfully to ${email}`);
    } catch (error) {
        console.error('❌ Failed to send rejection email:', error);
    }
};



module.exports = {
    getDashboardStats,
    getDashboardStatsNew,
    getPendingParkingSpots,
    verifyParkingSpot,
    getRecentActivities,
    getDashboardActivities,
    downloadDocument
};
