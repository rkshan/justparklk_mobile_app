const express = require('express');
const router = express.Router();
const profileController = require('../controllers/profileController');
const authMiddleware = require('../middlewares/authmiddleware');

// Apply authentication middleware to all routes
router.use(authMiddleware.verifyToken);

// Profile management routes
router.get('/', profileController.getProfile);
router.put('/', profileController.updateProfile);
router.post('/change-password', profileController.changePassword);
router.get('/stats', profileController.getUserStats);

// Test route
router.get('/test', (req, res) => {
    res.json({
        success: true,
        message: 'Profile routes working!',
        user: req.user
    });
});

module.exports = router;