const express = require('express');
const cors = require('cors');
const nodemailer = require('nodemailer');
const http = require('http');
const { Server } = require('socket.io');
const bodyParser = require('body-parser');
require('dotenv').config({ path: './backend/.env' });

// Import routes
const authRoutes = require('./routes/authroutes');
const parkingRoutes = require('./routes/parkingroutes');
const bookingRoutes = require('./routes/bookingroutes');
const paymentRoutes = require('./routes/paymentroutes');
const landownerRoutes = require('./routes/landownerroutes'); // New landowner routes
const profileRoutes = require('./routes/profileroutes'); // New profile routes
const municipalRoutes = require('./routes/municipalroutes'); // New municipal council routes
const driverRoutes = require('./routes/driverroutes'); // New driver routes
const iotRoutes = require('./routes/iotroutes'); // IoT routes
const { setIO } = require('./utils/socket'); // Socket utility
const app = express();
const server = http.createServer(app);

app.use(bodyParser.json());

//allow react frontend to connect 
const io = new Server(server, {
  cors: { origin: "*" }
});

io.on("connection", (socket) => {
  console.log("Client connected:", socket.id);
});

// Set io instance in socket utility
setIO(io);

// Database connection
const db = require('./Config/db');

// Test email configuration
const testEmailConfiguration = () => {
    console.log('🔧 Testing email configuration...');

    const transporter = nodemailer.createTransport({
        service: 'gmail',
        auth: {
            user: process.env.EMAIL_USER,
            pass: process.env.EMAIL_PASS
        }
    });

    transporter.verify((error, success) => {
        if (error) {
            console.log('❌ Email configuration failed:', error.message);
        } else {
            console.log('✅ Email configuration successful!');
        }
    });
};

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Root endpoint
app.get('/', (req, res) => {
    res.json({
        success: true,
        message: 'Welcome to JustPark API',
        version: '1.0.0',
        endpoints: {
            auth: '/api/auth',
            parking: '/api/parking',
            booking: '/api/booking',
            payment: '/api/payment',
            landowner: '/api/landowner', // New endpoint
            profile: '/api/profile', // New endpoint
            municipal: '/api/municipal', // New municipal council endpoint
            driver: '/api/driver', // New driver endpoint
            slots: '/api/slots' // IoT slots endpoint
        }
    });
});

// Routes
app.use('/api/auth', authRoutes);
app.use('/api/parking', parkingRoutes);
app.use('/api/booking', bookingRoutes);
app.use('/api/payment', paymentRoutes);
app.use('/api/landowner', landownerRoutes); // New landowner routes
app.use('/api/profile', profileRoutes); // New profile routes
app.use('/api/municipal', municipalRoutes); // New municipal council routes
app.use('/api/driver', driverRoutes); // New driver routes
app.use('/api/slots', iotRoutes); // IoT routes

// Error handling middleware
app.use((err, req, res, next) => {
    console.error(err.stack);

    // Use error status code if provided, otherwise default to 500
    const statusCode = err.statusCode || err.status || 500;

    // Use error message if provided, otherwise use a generic message
    const message = err.message || 'Something went wrong!';

    res.status(statusCode).json({
        success: false,
        message: message,
        ...(err.details && { details: err.details }) // Include additional details if available
    });
});

// Handle 404 routes
app.use('*', (req, res) => {
    res.status(404).json({
        success: false,
        message: 'Route not found'
    });
});

const PORT = process.env.PORT || 5000;

server.listen(PORT, () => {
    console.log(`\n🚀 Server running on port ${PORT}`);
    console.log(`🌐 Access: http://localhost:${PORT}`);
    console.log(`📋 API Endpoints:`);
    console.log(`\n🔐 Authentication:`);
    console.log(`  POST /api/auth/register - Register user`);
    console.log(`  POST /api/auth/login - Login user`);
    console.log(`  GET  /api/auth/verify-email - Verify email`);
    console.log(`\n🅿️ Parking:`);
    console.log(`  GET  /api/parking/search - Search parking lots`);
    console.log(`  GET  /api/parking/:id - Get parking lot details`);
    console.log(`  POST /api/parking/check-availability - Check slot availability`);
    console.log(`\n📝 Booking:`);
    console.log(`  POST /api/booking/create - Create new booking`);
    console.log(`  GET  /api/booking/:bookingId - Get booking details`);
    console.log(`  PATCH /api/booking/:bookingId/status - Update booking status`);
    console.log(`\n💳 Payment:`);
    console.log(`  POST /api/payment/process - Process payment`);
    console.log(`  GET  /api/payment/:bookingId - Get payment details`);
    console.log(`\n🏠 Landowner:`);
    console.log(`  GET  /api/landowner/dashboard - Get dashboard data`);
    console.log(`  POST /api/landowner/parking/add - Add new parking spot`);
    console.log(`  GET  /api/landowner/parking/:spotId - Get parking spot details`);
    console.log(`  PUT  /api/landowner/parking/:spotId - Update parking spot`);
    console.log(`  DELETE /api/landowner/parking/:spotId - Delete parking spot`);
    console.log(`  GET  /api/landowner/bookings - Get landowner bookings`);
    console.log(`\n🏛️ Municipal Council:`);
    console.log(`  GET  /api/municipal/dashboard/stats - Get dashboard statistics`);
    console.log(`  GET  /api/municipal/dashboard/activities - Get recent activities`);
    console.log(`  GET  /api/municipal/verify/parking - Get pending parking spots`);
    console.log(`  POST /api/municipal/verify/parking - Verify parking spot`);
    console.log(`\n👤 Profile:`);
    console.log(`  GET  /api/profile - Get user profile`);
    console.log(`  PUT  /api/profile - Update user profile`);
    console.log(`  POST /api/profile/change-password - Change password`);
    console.log(`  GET  /api/profile/stats - Get user statistics`);
    console.log(`\n🚗 Driver:`);
    console.log(`  GET  /api/driver/bookings - Get driver bookings`);
    console.log(`  GET  /api/driver/stats - Get driver statistics`);
    console.log(`\n🔧 IoT Slots:`);
    console.log(`  POST /api/slots/update - Update slot status from IoT device`);
    console.log(`  GET  /api/slots/status/:parkingId - Get current slot status`);
    console.log(`  GET  /api/slots/history/:parkingId - Get slot history logs`);
    console.log(`━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━`);

    // Test email configuration
    testEmailConfiguration();
});
