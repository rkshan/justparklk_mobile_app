const express = require('express');
const {register, login, verifyEmail} = require('../controllers/authcontroller');

const router = express.Router();

// POST /register - User registration endpoint
// Handles user registration with email verification
// Body: { full_name, email, nic, phone_number, user_type, password, confirm_password }
// Returns: { success, message, requiresVerification } or error
router.post('/register', register);

// POST /login - User login endpoint
// Authenticates user and returns JWT token
// Body: { email, password }
// Returns: { success, message, token, dashboardUrl, user } or error
router.post('/login', login);

// GET /verify-email - Email verification endpoint
// Verifies user email using JWT token
// Query: { token, email }
// Returns: HTML success page or error page
router.get('/verify-email', verifyEmail);

module.exports = router;
