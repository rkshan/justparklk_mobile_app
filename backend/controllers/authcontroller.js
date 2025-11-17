const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const db = require('../Config/db');
const { sendVerificationEmail } = require('../utils/emailService');

/**
 * Helper function to execute database queries with retry logic
 * @param {string} sql - SQL query string
 * @param {Array} params - Query parameters
 * @param {number} maxRetries - Maximum retry attempts
 * @param {number} retryDelay - Delay between retries in ms
 * @returns {Promise} Query result
 */
const executeQueryWithRetry = (sql, params, maxRetries = 3, retryDelay = 1000) => {
    return new Promise((resolve, reject) => {
        let attempts = 0;

        const attemptQuery = () => {
            attempts++;
            db.query(sql, params, (err, result) => {
                if (err) {
                    if (err.code === 'PROTOCOL_CONNECTION_LOST' && attempts < maxRetries) {
                        setTimeout(attemptQuery, retryDelay);
                        return;
                    }
                    reject(err);
                } else {
                    resolve(result);
                }
            });
        };

        attemptQuery();
    });
};

/**
 * Validates user registration input
 * @param {Object} userData - User registration data
 * @returns {Object} Validation result with success and message
 */
const validateRegistrationInput = (userData) => {
    const { full_name, email, nic, phone_number, user_type, password, confirm_password } = userData;

    if (!full_name || !email || !nic || !phone_number || !user_type || !password || !confirm_password) {
        return { success: false, message: 'All fields are required' };
    }

    if (password !== confirm_password) {
        return { success: false, message: 'Passwords do not match' };
    }

    if (!["municipal", "driver", "landowner", "Driver", "Landowner"].includes(user_type)) {
        return { success: false, message: 'Invalid user type' };
    }

    return { success: true };
};

/**
 * Checks if user already exists in database
 * @param {string} email - User email
 * @param {string} nic - User NIC
 * @returns {Promise<boolean>} True if user exists
 */
const checkUserExists = async (email, nic) => {
    const checkUserSql = "SELECT * FROM users WHERE email = ? OR nic = ?";
    const result = await executeQueryWithRetry(checkUserSql, [email, nic]);
    return result.length > 0;
};

/**
 * Hashes user password
 * @param {string} password - Plain text password
 * @returns {Promise<string>} Hashed password
 */
const hashPassword = (password) => {
    return new Promise((resolve, reject) => {
        const saltRounds = 10;
        bcrypt.hash(password, saltRounds, (err, hashedPassword) => {
            if (err) {
                reject(err);
            } else {
                resolve(hashedPassword);
            }
        });
    });
};

/**
 * Creates JWT verification token
 * @param {Object} userData - User data to encode
 * @returns {string} JWT token
 */
const createVerificationToken = (userData) => {
    const jwtSecret = process.env.JWT_SECRET || "temporary_secret";
    return jwt.sign(userData, jwtSecret, { expiresIn: '24h' });
};

/**
 * Handles user registration
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 */
exports.register = async (req, res) => {
    try {
        console.log("Registration attempt started");

        // Validate input
        const validation = validateRegistrationInput(req.body);
        if (!validation.success) {
            return res.status(400).json({
                success: false,
                message: validation.message
            });
        }

        const { full_name, email, nic, phone_number, user_type, password } = req.body;

        // Check if user already exists
        const userExists = await checkUserExists(email, nic);
        if (userExists) {
            return res.status(400).json({
                success: false,
                message: "User already exists with this email or NIC"
            });
        }

        // Hash password
        const hashedPassword = await hashPassword(password);

        // Create verification token
        const registrationData = {
            full_name,
            email,
            nic,
            phone_number,
            user_type,
            password: hashedPassword
        };

        const verificationToken = createVerificationToken(registrationData);

        // Send verification email
        try {
            await sendVerificationEmail(email, full_name, verificationToken);

            res.status(200).json({
                success: true,
                message: "Please check your email and verify your account to complete registration.",
                requiresVerification: true
            });
        } catch (emailError) {
            console.error('Failed to send verification email:', emailError);
            res.status(500).json({
                success: false,
                message: "Failed to send verification email"
            });
        }
    } catch (error) {
        console.error('Registration error:', error);
        res.status(500).json({
            success: false,
            message: "Registration failed"
        });
    }
};

const loginUser = (req, res) => {
    console.log("Login attempt started");
    console.log('Login data received:', {email: req.body.email});
    const { email, password } = req.body;
    if (!email || !password) {
        console.log("Login failed: Missing email or password");
        return res.status(400).json({
            success: false,
            message: 'Email and password are required'
        });
    }
    const findUserSql = "SELECT * FROM users WHERE email = ?";
    console.log("Searching for user in database",email);
    db.query(findUserSql, [email], (err, result) => {
        if (err) {
            console.error("Database error:", err);
            return res.status(500).json({
                success: false,
                message: "Database error"
            });
        }
        if (result.length === 0) {
            console.log("Login failed: User not found",email);
            return res.status(401).json({
                success: false,
                message: "Invalid email or password"
            });
        }
        console.log("User found in database", result[0].email);

        const user = result[0];
        if (!user.is_verified) {
            return res.status(403).json({
                success: false,
                message: "Please verify your email before logging in."
            });
        }
        bcrypt.compare(password, user.password, (err, isMatch) => {
            if (err) {
                console.error("Error comparing passwords:", err);
                return res.status(500).json({
                    success: false,
                    message: "Error comparing passwords"
                });
            }
            if (!isMatch) {
                console.log("Login failed: Invalid password for user");
                return res.status(401).json({
                    success: false,
                    message: "Invalid email or password"
                });
            }
            console.log("Password matched for user", user.email);
            const jwtSecret = process.env.JWT_SECRET || "temporary_secret";
            const token = jwt.sign(
                {
                    userId: user.id,
                    email: user.email,
                    userType: user.user_type
                },
                jwtSecret,
                { expiresIn: "24h" }
            );

            // Set dashboardUrl based on user type
            let dashboardUrl = "";
            if (user.user_type.toLowerCase() === 'driver') {
                dashboardUrl = "/search";
            } else if (user.user_type.toLowerCase() === 'landowner') {
                dashboardUrl = "/dashboard/landowner";
            } else if (user.user_type.toLowerCase() === 'municipal') {
                dashboardUrl = "/dashboard/municipal";
            }
            console.log("Login successful, sending response");

            res.status(200).json({
                success: true,
                message: "Login successful",
                token: token,
                dashboardUrl: dashboardUrl,
                user: {
                    id: user.id,
                    full_name: user.full_name,
                    email: user.email,
                    user_type: user.user_type
                }
            });
        });
    });
}

const verifyEmail = (req, res) => {
    const { token, email } = req.query;
    if (!token || !email) {
        return res.status(400).send(`
            <html>
            <head><title>Verification Failed</title></head>
            <body style="font-family: Arial, sans-serif; text-align: center; padding: 50px;">
                <h2>Invalid Verification Link</h2>
                <p>The verification link is invalid or expired.</p>
                <a href="http://localhost:3000/login" style="color: #007bff; text-decoration: none;">Go to Login</a>
            </body>
            </html>
        `);
    }

    // Verify JWT token
    const jwtSecret = process.env.JWT_SECRET || "temporary_secret";
    let decoded;
    try {
        decoded = jwt.verify(token, jwtSecret);
    } catch (err) {
        console.error("JWT verification failed:", err);
        return res.status(400).send(`
            <html>
            <head><title>Verification Failed</title></head>
            <body style="font-family: Arial, sans-serif; text-align: center; padding: 50px;">
                <h2>Verification Failed</h2>
                <p>The verification link is invalid or expired.</p>
                <a href="http://localhost:3000/login" style="color: #007bff; text-decoration: none;">Go to Login</a>
            </body>
            </html>
        `);
    }

    // Check if email matches
    if (decoded.email !== email) {
        return res.status(400).send(`
            <html>
            <head><title>Verification Failed</title></head>
            <body style="font-family: Arial, sans-serif; text-align: center; padding: 50px;">
                <h2>Verification Failed</h2>
                <p>The verification link is invalid.</p>
                <a href="http://localhost:3000/login" style="color: #007bff; text-decoration: none;">Go to Login</a>
            </body>
            </html>
        `);
    }

    // Insert user into database
    const insertUserSql = "INSERT INTO users (full_name, email, nic, phone_number, user_type, password, is_verified) VALUES (?, ?, ?, ?, ?, ?, 1)";
    db.query(insertUserSql, [decoded.full_name, decoded.email, decoded.nic, decoded.phone_number, decoded.user_type, decoded.password], (err, result) => {
        if (err) {
            console.error("Error inserting user after verification:", err);
            if (err.code === 'ER_DUP_ENTRY') {
                return res.status(400).send(`
                    <html>
                    <head><title>Verification Failed</title></head>
                    <body style="font-family: Arial, sans-serif; text-align: center; padding: 50px;">
                        <h2>Verification Failed</h2>
                        <p>This email is already registered and verified.</p>
                        <a href="http://localhost:3000/login" style="color: #007bff; text-decoration: none;">Go to Login</a>
                    </body>
                    </html>
                `);
            }
            return res.status(500).send(`
                <html>
                <head><title>Verification Error</title></head>
                <body style="font-family: Arial, sans-serif; text-align: center; padding: 50px;">
                    <h2>Verification Error</h2>
                    <p>There was an error completing your registration. Please try again.</p>
                    <a href="http://localhost:3000/login" style="color: #007bff; text-decoration: none;">Go to Login</a>
                </body>
                </html>
            `);
        }

        console.log("User registered successfully after verification");

        // Get the inserted user ID
        const userId = result.insertId;

        // Generate JWT token for automatic login
        const jwtSecret = process.env.JWT_SECRET || "temporary_secret";
        const token = jwt.sign(
            {
                userId: userId,
                email: decoded.email,
                userType: decoded.user_type
            },
            jwtSecret,
            { expiresIn: "24h" }
        );

        // Determine dashboard URL based on user type
        const userType = decoded.user_type.toLowerCase();
        let dashboardUrl = "";
        if (userType === 'driver') {
            dashboardUrl = "/search";
        } else if (userType === 'landowner') {
            dashboardUrl = "/dashboard/landowner";
        } else if (userType === 'municipal') {
            dashboardUrl = "/dashboard/municipal";
        } else {
            dashboardUrl = "/login"; // fallback
        }

        // Redirect to verification success page with token and dashboard URL for automatic login
        const redirectUrl = `http://localhost:3000/verification-success?token=${encodeURIComponent(token)}&dashboardUrl=${encodeURIComponent(dashboardUrl)}`;
        res.redirect(redirectUrl);
    });
};

module.exports = {
    register: exports.register,
    login: loginUser,
    verifyEmail: verifyEmail
};
            