const admin = require("firebase-admin");
const nodemailer = require("nodemailer");
const Setting = require("../server/setting/setting.model");

// Send FCM notification to a single user
exports.sendFCMNotification = async (fcmToken, title, body) => {
  try {
    if (!fcmToken) return;

    const initFirebase = require("./privateKey");
    const adminPromise = await initFirebase;

    const payload = {
      token: fcmToken,
      notification: {
        title: title,
        body: body,
      },
      data: {
        type: "APPROVAL_PENDING",
      },
    };

    const response = await adminPromise.messaging().send(payload);
    console.log("FCM Notification sent successfully:", response);
    return response;
  } catch (error) {
    console.error("Error sending FCM notification:", error);
  }
};

// Send Email notification
// Note: This requires SMTP credentials in environment variables or Setting model
exports.sendEmailNotification = async (toEmail, subject, text) => {
  try {
    const transporter = nodemailer.createTransport({
      host: process.env.SMTP_HOST || "smtp.gmail.com",
      port: process.env.SMTP_PORT || 587,
      secure: process.env.SMTP_SECURE === "true", // true for 465, false for other ports
      auth: {
        user: process.env.SMTP_USER,
        pass: process.env.SMTP_PASS,
      },
    });

    if (!process.env.SMTP_USER || !process.env.SMTP_PASS) {
      console.log("SMTP credentials not configured. Skipping email to:", toEmail);
      return;
    }

    const info = await transporter.sendMail({
      from: `"${process.env.APP_NAME || "Chat All U Can"}" <${process.env.SMTP_USER}>`,
      to: toEmail,
      subject: subject,
      text: text,
    });

    console.log("Email sent successfully to:", toEmail, "MessageId:", info.messageId);
    return info;
  } catch (error) {
    console.error("CRITICAL SMTP ERROR for:", toEmail);
    console.error("Message:", error.message);
    if (error.code === 'EAUTH') {
        console.error("AUTHENTICATION FAILED: Check SMTP_USER and SMTP_PASS in .env");
    } else if (error.code === 'ECONNREFUSED') {
        console.error("CONNECTION REFUSED: Check SMTP_HOST and SMTP_PORT");
    }
    return { status: false, error: error.message };
  }
};
