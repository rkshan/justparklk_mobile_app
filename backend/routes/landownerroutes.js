const express = require('express');
const router = express.Router();
const landownerController = require('../controllers/landownercontroller');
const spotManagementController = require('../controllers/spotmanagmentcontroller');
const authMiddleware = require('../middlewares/authmiddleware');

// Apply authentication middleware to all routes
router.use(authMiddleware.verifyToken);

// Dashboard routes (landowner only)
router.use('/dashboard', authMiddleware.requireRole(['landowner']));
router.get('/dashboard', landownerController.getDashboard);

// Parking spot management routes
// Allow both landowners and drivers to add parking spots
router.post('/parking/add', authMiddleware.requireRole(['landowner', 'driver']), landownerController.addParkingSpot);

// Other parking spot routes (landowner only)
router.use('/parking/:spotId', authMiddleware.requireRole(['landowner']));
router.get('/parking/:spotId', landownerController.getParkingSpotDetails);
router.put('/parking/:spotId', landownerController.updateParkingSpot);
router.delete('/parking/:spotId', landownerController.deleteParkingSpot);

// Individual spot management routes
router.get('/spot-management/:parkingId', spotManagementController.getSpotManagement);
router.post('/spot-management/update-status', spotManagementController.updateSpotStatus);

// Booking management routes
router.get('/bookings', landownerController.getBookings);

// Analytics routes
router.get('/analytics/revenue', spotManagementController.getRevenueAnalytics);

// Test route
router.get('/test', (req, res) => {
    res.json({
        success: true,
        message: 'Landowner routes working!',
        user: req.user
    });
});

module.exports = router;