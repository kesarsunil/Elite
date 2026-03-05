# Firebase Cloud Messaging Server Key Setup

## ⚠️ IMPORTANT: Required for Wake-Up Notifications

To enable notifications when your phone is **asleep/locked**, you need to add your Firebase Cloud Messaging (FCM) **Server Key**.

## How to Get Your FCM Server Key

### Step 1: Go to Firebase Console

1. Open your browser
2. Go to: https://console.firebase.google.com/
3. Select your project: **fatt-3b2a1**

### Step 2: Navigate to Cloud Messaging Settings

1. Click the **⚙️ Settings** icon (gear icon) in the left sidebar
2. Click **Project settings**
3. Click the **Cloud Messaging** tab at the top

### Step 3: Find Your Server Key

1. Scroll down to the **Cloud Messaging API (Legacy)** section
2. You'll see **Server key**: `AAAA...` (a long string starting with "AAAA")
3. Click the **📋 Copy** button next to the server key

### Step 4: Update the Code

1. Open the file: `lib/services/fcm_service.dart`
2. Find line 8:
   ```dart
   static const String _serverKey = 'YOUR_SERVER_KEY_HERE';
   ```
3. Replace `YOUR_SERVER_KEY_HERE` with your actual server key:
   ```dart
   static const String _serverKey = 'AAAAxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx';
   ```
4. Save the file

### Step 5: Run the App

```bash
flutter run
```

---

## How It Works

### Before (Firestore Listener Only)

- ❌ Notifications only appear when app is open
- ❌ Phone must be unlocked to receive notifications
- ❌ Doesn't wake up sleeping device

### After (FCM Push Notifications)

- ✅ Notifications appear even when app is closed
- ✅ Wakes up phone from sleep mode
- ✅ Shows on lock screen
- ✅ Works like WhatsApp/Instagram notifications

---

## Testing

1. **Lock your phone** (press power button)
2. **Faculty takes attendance** from another device
3. **Your phone should wake up** and show notification on lock screen!

---

## Troubleshooting

### "Error 401: Unauthorized"

- Your server key is incorrect
- Double-check you copied the entire key from Firebase Console

### "Error 404: Not Found"

- Cloud Messaging API might not be enabled
- Go to Firebase Console → Cloud Messaging → Enable the API

### Still Not Working?

- Make sure student has logged in at least once (to save FCM token)
- Check that phone has internet connection
- Verify notification permissions are granted

---

## Security Note

⚠️ **Never commit your server key to GitHub or public repositories!**

The server key should be kept private. In production apps, this would be stored on a backend server, not in the mobile app code.

---

## Need Help?

Check the console logs when faculty takes attendance. You should see:

```
🔔 Sending FCM push notifications to X students...
📤 FCM message sent successfully
✅ Sent FCM notification to student@email.com
```
