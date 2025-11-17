const express = require('express');
const router = express.Router();
const municipalController = require('../controllers/municipalcontroller');
const municipalCouncilController = require('../controllers/municipalCouncilController');
const authMiddleware = require('../middlewares/authmiddleware');
const db = require('../Config/db');
const nodemailer = require('nodemailer');

// Apply authentication middleware to all municipal routes
router.use(authMiddleware.verifyToken);

// Additional check for municipal council role
router.use((req, res, next) => {
    if (req.user.userType !== 'municipal') {
        return res.status(403).json({
            success: false,
            message: 'Access denied. Municipal council role required.'
        });
    }
    next();
});

// GET /dashboard/stats - Get municipal council dashboard statistics
router.get('/dashboard/stats', municipalController.getDashboardStatsNew);

// GET /dashboard/activities - Get recent activities for dashboard
router.get('/dashboard/activities', municipalController.getDashboardActivities);

// GET /verify/parking - Get all pending parking spots for verification
router.get('/verify/parking', municipalController.getPendingParkingSpots);

// POST /verify/parking - Verify (approve/reject) a parking spot
router.post('/verify/parking', municipalController.verifyParkingSpot);

// GET /download/:documentType/:parkingId - Download document from Supabase
router.get('/download/:documentType/:parkingId', municipalController.downloadDocument);

// GET /landowners - Get approved and rejected landowner details
router.get('/landowners', municipalCouncilController.getLandownerDetails);

module.exports = router;
