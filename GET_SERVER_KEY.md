# Get Your Firebase Server Key - Quick Guide

## 🔑 You NEED this for wake-up notifications!

### Quick Steps:

1. **Open Firebase Console**: https://console.firebase.google.com/project/fatt-3b2a1/settings/cloudmessaging

2. **Enable Cloud Messaging API (if not enabled)**:
   - Look for "Cloud Messaging API (Legacy)"
   - If you see "Enable" button, click it

3. **Copy Server Key**:
   - Find "Server key" under "Cloud Messaging API (Legacy)"
   - It looks like: `AAAAxxxxxxx...` (long string)
   - Click the copy icon 📋

4. **Paste it in your code**:
   - Open: `lib/services/fcm_service.dart`
   - Line 10: Replace `YOUR_SERVER_KEY_HERE` with your actual key
   - Example:
     ```dart
     static const String _serverKey = 'AAAAxxx_your_actual_key_here_xxx';
     ```

5. **Save and Run**:
   ```bash
   flutter run
   ```

---

## ⚠️ CRITICAL: Why it's not working now

**Without the server key:**

- ❌ FCM cannot authenticate your requests
- ❌ Notifications won't be sent to FCM servers
- ❌ Phone won't wake up from sleep

**With the server key:**

- ✅ FCM accepts your requests
- ✅ Notifications reach Google's servers
- ✅ Phone wakes up and shows notification

---

## Can't Find Server Key?

### Option 1: Check if Cloud Messaging API is enabled

- Go to: https://console.cloud.google.com/apis/library/fcm.googleapis.com?project=fatt-3b2a1
- Click "ENABLE" if not enabled

### Option 2: Use Firebase Admin SDK (Alternative)

If server key doesn't appear, you might need to use Firebase Admin SDK, but the current implementation with server key is simpler for testing.

---

## Test After Adding Key

1. **Student logs in** (saves FCM token)
2. **Lock phone completely** (sleep mode)
3. **Faculty takes attendance** from another device
4. **Phone should wake up** with notification! 🎉
