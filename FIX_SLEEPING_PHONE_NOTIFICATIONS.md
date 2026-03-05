# ⚠️ NOTIFICATIONS NOT WORKING ON SLEEPING PHONE - FIX GUIDE

## Problem

Notifications only work when app is open, NOT when phone is sleeping/locked.

## Root Cause

**Missing Firebase Cloud Messaging (FCM) Server Key**

Without this key, your app cannot send push notifications to Google's FCM servers, which means sleeping phones never receive the notification.

---

## ✅ SOLUTION (3 Minutes)

### Step 1: Get Your FCM Server Key

1. **Click this link** (replace with your actual project):

   ```
   https://console.firebase.google.com/project/fatt-3b2a1/settings/cloudmessaging
   ```

2. **Look for "Cloud Messaging API (Legacy)"**
   - You might need to scroll down
   - If you see an "Enable" button → Click it first

3. **Find "Server key"**
   - It's a long string starting with `AAAA...`
   - Example: `AAAAxxx...very_long_string...xxx`

4. **Copy it** (click the 📋 copy icon)

---

### Step 2: Update Your Code

1. Open this file: **`lib/services/fcm_service.dart`**

2. Find **line 10** (currently says):

   ```dart
   static const String _serverKey = 'YOUR_SERVER_KEY_HERE';
   ```

3. **Replace** `YOUR_SERVER_KEY_HERE` with your actual key:

   ```dart
   static const String _serverKey = 'AAAAxxx_paste_your_key_here_xxx';
   ```

   ⚠️ Keep the quotes `' '` around it!

4. **Save the file** (Ctrl+S)

---

### Step 3: Restart the App

```bash
flutter run
```

---

## 🧪 Test It

### Before Fix:

1. Open app → Notifications work ✅
2. Close app → Notifications work ✅
3. Lock phone (sleep mode) → **Notifications DON'T work** ❌

### After Fix:

1. Open app → Notifications work ✅
2. Close app → Notifications work ✅
3. **Lock phone (sleep mode) → Notifications WORK!** ✅

---

## How to Test Properly

### On Student Phone:

1. Login to student account
2. **Lock the phone completely** (press power button)
3. Wait 10 seconds (let it go to deep sleep)

### On Faculty Phone:

1. Take attendance
2. Mark students present/absent
3. Click "Save Attendance"

### Expected Result:

- Student's locked phone **wakes up**
- Notification appears on **lock screen**
- Shows: "✅ Present" or "❌ Absent"
- Just like WhatsApp/Instagram notifications!

---

## 🔍 Debugging

When you take attendance, check the console logs. You should see:

### ❌ WITHOUT Server Key:

```
❌❌❌ CRITICAL ERROR ❌❌❌
⚠️  FCM Server Key NOT configured!
```

### ✅ WITH Server Key:

```
🔔 Sending FCM push notifications to 5 students...
📡 Sending FCM request to: https://fcm.googleapis.com/fcm/send
📤 ✅ FCM message sent successfully!
✅ Sent FCM notification to student@email.com
```

---

## Common Issues

### Issue 1: "ERROR 401: Invalid Server Key"

**Solution**: You copied the wrong key. Go back to Firebase Console and copy the **Server key** (not Client ID or anything else).

### Issue 2: "ERROR 404: FCM API not found"

**Solution**: Enable Cloud Messaging API:

- Go to: https://console.cloud.google.com/apis/library/fcm.googleapis.com?project=fatt-3b2a1
- Click "ENABLE"

### Issue 3: Still not working after adding key

**Check:**

1. Student logged in at least once? (saves FCM token)
2. Phone has internet connection?
3. Notification permissions granted?
4. Did you restart the app after adding key?

---

## Why This is Needed

### Without FCM Server Key:

- App can only use **Firestore listeners**
- Listeners require app to be **somewhat active**
- Sleeping phone = app is **completely inactive**
- **No notifications** 😞

### With FCM Server Key:

- App sends requests to **Google's FCM servers**
- FCM servers **push** to sleeping phones
- Phone **wakes up** to show notification
- Works **exactly like WhatsApp** 🎉

---

## Security Note

⚠️ In production apps, this server key should be stored on a backend server, not in the mobile app. But for testing/college projects, this is fine.

---

## Need Help?

If you followed all steps and it's still not working:

1. Show me the console logs when you take attendance
2. Confirm you see the "📤 ✅ FCM message sent successfully!" message
3. Make sure student has logged in at least once (to save their FCM token)
