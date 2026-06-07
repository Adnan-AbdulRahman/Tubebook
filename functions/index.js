const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

const messaging = getMessaging();

/**
 * 👋 4. Welcome Notification — Trigger when a new user registers
 */
exports.sendWelcomeNotification = onDocumentCreated("users/{userId}", async (event) => {
  const data = event.data?.data();
  if (!data) return console.log("❌ No user data found");

  const token = data.fcmToken;
  if (!token) {
    console.log("⚠️ No FCM token for user:", data.email);
    return null;
  }

  const message = {
    token: token,
    notification: {
      title: "🎉 Welcome to E-Oka!",
      body: `Hello ${data.fullName}! Your account has been created successfully.`,
    },
    android: { priority: "high" },
  };

  try {
    await messaging.send(message);
    console.log("✅ Welcome notification sent to:", data.email);
  } catch (error) {
    console.error("❌ Error sending welcome notification:", error);
  }

  return null;
});
