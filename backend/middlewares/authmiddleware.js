const jwt = require('jsonwebtoken');
const db = require('../Config/db');

// Verify JWT token
const verifyToken = (req, res, next) => {
    const token = req.header('Authorization')?.replace('Bearer ', '') || 
                 req.header('x-auth-token') ||
                 req.query.token;

    if (!token) {
        return res.status(401).json({
            success: false,
            message: 'Access denied. No token provided.'
        });
    }

    try {
        const jwtSecret = process.env.JWT_SECRET || "temporary_secret";
        const decoded = jwt.verify(token, jwtSecret);
        
        // Add user info to request object
        req.user = {
            userId: decoded.userId,
            email: decoded.email,
            userType: decoded.userType
        };
        
        next();
    } catch (error) {
        console.error('Token verification failed:', error.message);
        return res.status(401).json({
            success: false,
            message: 'Invalid token'
        });
    }
};

// Check if user has required role
const requireRole = (allowedRoles) => {
    return (req, res, next) => {
        const userType = req.user.userType;
        
        if (!allowedRoles.includes(userType)) {
            return res.status(403).json({
                success: false,
                message: `Access denied. Required role: ${allowedRoles.join(' or ')}`
            });
        }
        
        next();
    };
};

// Check if user account is verified
const requireVerified = (req, res, next) => {
    const userId = req.user.userId;
    
    const sql = "SELECT is_verified FROM users WHERE id = ?";
    
    db.query(sql, [userId], (err, result) => {
        if (err) {
            console.error('Error checking user verification:', err);
            return res.status(500).json({
                success: false,
                message: 'Error verifying user status'
            });
        }

        if (result.length === 0) {
            return res.status(404).json({
                success: false,
                message: 'User not found'
            });
        }

        if (!result[0].is_verified) {
            return res.status(403).json({
                success: false,
                message: 'Account not verified. Please verify your email first.'
            });
        }

        next();
    });
};

// Optional authentication (for routes that work with or without login)
const optionalAuth = (req, res, next) => {
    const token = req.header('Authorization')?.replace('Bearer ', '') || 
                 req.header('x-auth-token') ||
                 req.query.token;

    if (!token) {
        // No token provided, continue without authentication
        req.user = null;
        return next();
    }

    try {
        const jwtSecret = process.env.JWT_SECRET || "temporary_secret";
        const decoded = jwt.verify(token, jwtSecret);
        
        req.user = {
            userId: decoded.userId,
            email: decoded.email,
            userType: decoded.userType
        };
        
        next();
    } catch (error) {
        // Invalid token, continue without authentication
        req.user = null;
        next();
    }
};

module.exports = {
    verifyToken,
    requireRole,
    requireVerified,
    optionalAuth
};