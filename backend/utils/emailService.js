const nodemailer = require('nodemailer');
const fs = require('fs');
const path = require('path');

/**
 * Creates and configures the email transporter
 * @returns {Object} Configured nodemailer transporter
 */
const createTransporter = () => {
    return nodemailer.createTransport({
        host: 'smtp.gmail.com',
        port: 587,
        secure: false,
        requireTLS: true,
        auth: {
            user: process.env.EMAIL_USER,
            pass: process.env.EMAIL_PASS
        },
        tls: {
            rejectUnauthorized: false
        },
        connectionTimeout: 30000,
        greetingTimeout: 30000,
        socketTimeout: 30000,
        debug: true,
        logger: true
    });
};

/**
 * Loads and processes the email template
 * @param {string} verifyUrl - Verification URL
 * @param {string} fullName - User's full name
 * @param {string} email - User's email
 * @returns {Object} Email content with HTML and text
 */
const loadEmailTemplate = (verifyUrl, fullName, email) => {
    const simpleTemplatePath = path.resolve(__dirname, 'verificationEmailTemplate_simple.html');
    const complexTemplatePath = path.resolve(__dirname, 'verificationEmailTemplate.html');

    let emailHtml;
    let templateUsed = 'none';

    try {
        // Try simple template first
        if (fs.existsSync(simpleTemplatePath)) {
            emailHtml = fs.readFileSync(simpleTemplatePath, 'utf8');
            templateUsed = 'simple';

            // Verify template contains required placeholders
            if (!emailHtml.includes('{{USER_NAME}}') ||
                !emailHtml.includes('{{VERIFICATION_URL}}') ||
                !emailHtml.includes('{{USER_EMAIL}}')) {
                throw new Error('Simple template missing required placeholders');
            }
        } else {
            throw new Error('Simple template not found');
        }
    } catch (simpleError) {
        try {
            // Try complex template
            if (fs.existsSync(complexTemplatePath)) {
                emailHtml = fs.readFileSync(complexTemplatePath, 'utf8');
                templateUsed = 'complex';

                // Verify template contains required placeholders
                if (!emailHtml.includes('{{USER_NAME}}') ||
                    !emailHtml.includes('{{VERIFICATION_URL}}') ||
                    !emailHtml.includes('{{USER_EMAIL}}')) {
                    throw new Error('Complex template missing required placeholders');
                }
            } else {
                throw new Error('Complex template not found');
            }
        } catch (complexError) {
            // Fallback to simple HTML
            emailHtml = `<p>Click <a href="${verifyUrl}">here</a> to verify your email and complete your registration.</p>`;
            templateUsed = 'fallback';
        }
    }

    // Replace placeholders
    emailHtml = emailHtml
        .replace(/{{USER_NAME}}/g, fullName)
        .replace(/{{VERIFICATION_URL}}/g, verifyUrl)
        .replace(/{{USER_EMAIL}}/g, email);

    // Create plain text version
    const textContent = `Welcome to JustPark.lk, ${fullName}!

Thank you for joining our community! We're excited to help you find and manage parking spaces effortlessly across Sri Lanka.

To complete your registration and unlock access to your personalized dashboard, please verify your email address by clicking the link below:

${verifyUrl}

This verification link will expire in 24 hours for your security. After verification, you'll be automatically logged in and redirected to your dashboard!

If you didn't create an account with JustPark.lk, please ignore this email.

Best regards,
JustPark.lk Team`;

    return { emailHtml, textContent, templateUsed };
};

/**
 * Sends verification email to user
 * @param {string} email - Recipient email
 * @param {string} fullName - User's full name
 * @param {string} verificationToken - JWT verification token
 * @returns {Promise} Send result
 */
const sendVerificationEmail = async (email, fullName, verificationToken) => {
    const transporter = createTransporter();
    const verifyUrl = `http://localhost:5000/api/auth/verify-email?token=${verificationToken}&email=${encodeURIComponent(email)}`;

    const { emailHtml, textContent, templateUsed } = loadEmailTemplate(verifyUrl, fullName, email);

    const mailOptions = {
        from: process.env.EMAIL_USER,
        to: email,
        subject: 'Verify your email for JustPark.lk',
        html: emailHtml,
        text: textContent
    };

    return new Promise((resolve, reject) => {
        transporter.sendMail(mailOptions, (error, info) => {
            if (error) {
                console.error('Error sending verification email:', error.message);
                reject(error);
            } else {
                console.log('Verification email sent successfully');
                resolve(info);
            }
        });
    });
};

/**
 * Sends a general email
 * @param {string} email - Recipient email
 * @param {string} subject - Email subject
 * @param {string} html - Email HTML content
 * @returns {Promise} Send result
 */
const sendEmail = async (email, subject, html) => {
    const transporter = createTransporter();

    const mailOptions = {
        from: process.env.EMAIL_USER,
        to: email,
        subject: subject,
        html: html
    };

    return new Promise((resolve, reject) => {
        transporter.sendMail(mailOptions, (error, info) => {
            if (error) {
                console.error('Error sending email:', error.message);
                reject(error);
            } else {
                console.log('Email sent successfully');
                resolve(info);
            }
        });
    });
};

module.exports = {
    sendVerificationEmail,
    sendEmail
};
