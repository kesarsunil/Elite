# 📱 Testing Push Notifications

## ✅ App Status: Running Successfully!

The app is now live with push notification support. Follow this guide to test all notification features.

---

## 🧪 Test Scenario 1: Low Attendance Notification

### Steps:

1. **Login as HOD**
   - Email: `99230041026@gmail.com`
   - Password: `123456`

2. **Add a Test Student**
   - Click "➕ Add Student"
   - Name: `Test Student`
   - Email: `teststudent@college.com`
   - Student ID: `TEST001`

3. **Add a Test Faculty**
   - Click "➕ Add Faculty"
   - Name: `Dr. Smith`
   - Email: `smith@college.com`

4. **Login as Faculty (Dr. Smith)**
   - Logout from HOD
   - Select "Faculty Login"
   - Email: `smith@college.com`

5. **Mark Attendance (Make Student Absent)**
   - Click "Take Attendance"
   - **UNCHECK the checkbox** for `Test Student` (mark as absent)
   - Click "💾 Save Attendance"
   - **Repeat this 4 times** (take attendance 4 sessions, all absent)

6. **Login as Student**
   - Logout from Faculty
   - Select "Student Login"
   - Email: `teststudent@college.com`

7. **Check Notifications**
   - Click "View Attendance"
   - **Pull down notification bar** on your Android device
   - You should see: 📱 **"Low Attendance Alert! ⚠️"**
   - Notification will say: _"Dear teststudent, your attendance with Dr. Smith is 0.0%. Minimum required: 75%"_

### Expected Result:

✅ Red warning card appears in app
✅ Push notification appears in notification bar (outside app)
✅ Notification persists even if you close the app

---

## 🧪 Test Scenario 2: Attendance Marked Notification

### Steps:

1. **Login as Faculty**
   - Email: `smith@college.com`

2. **Take Attendance Again**
   - Click "Take Attendance"
   - Mark any student (check or uncheck)
   - Click "💾 Save Attendance"

3. **Check Notification Bar**
   - Pull down notification bar immediately
   - You should see: 📱 **"✅ Attendance Marked"**
   - Body: _"Dr. Smith has marked attendance for today"_

### Expected Result:

✅ Notification appears immediately after saving attendance
✅ Works even if app is in background
✅ Can tap notification to open app

---

## 🧪 Test Scenario 3: Background Notifications

### Steps:

1. **Mark Attendance with App in Background**
   - Have a faculty login and start taking attendance
   - Press **Home button** to minimize app (don't close it)
   - Save attendance from another device OR wait for another faculty
2. **Close App Completely**
   - Swipe away app from recent apps
   - App is now completely terminated
3. **Trigger Notification**
   - Login from another device (or use web)
   - Mark attendance

### Expected Result:

✅ Notification still appears in notification bar
✅ Works even when app is completely closed
✅ Tap notification to launch app

---

## 🔔 Notification Permission Testing

### First Launch:

1. **Uninstall the app** (if already installed)
2. **Reinstall and run** `flutter run`
3. **First time opening** the app:
   - Android will ask: **"Allow fatt to send you notifications?"**
   - Click **"Allow"**

### If Permission Was Denied:

Go to: **Android Settings > Apps > fatt > Notifications > Enable**

---

## 📊 Notification Appearance

### Low Attendance Alert:

```
┌─────────────────────────────────────┐
│ 📱 Low Attendance Alert! ⚠️         │
│                                     │
│ Dear teststudent, your attendance   │
│ with Dr. Smith is 45.5%. Minimum    │
│ required: 75%                       │
│                                     │
│ Just now                            │
└─────────────────────────────────────┘
```

### Attendance Marked:

```
┌─────────────────────────────────────┐
│ 📱 ✅ Attendance Marked              │
│                                     │
│ Dr. Smith has marked attendance     │
│ for today                           │
│                                     │
│ Just now                            │
└─────────────────────────────────────┘
```

---

## 🎯 Advanced Testing

### Test Notification Tapping:

1. When notification appears, **tap on it**
2. App should open (if closed) or come to foreground
3. Currently opens to main screen (can be customized for specific pages)

### Test Multiple Notifications:

1. Have multiple faculty mark attendance
2. Each should trigger a separate notification
3. Notification bar should stack them

### Test Low Attendance for Multiple Faculty:

1. Have 2 different faculty mark attendance
2. Student is absent in both
3. Student should see **2 warning cards** + **2 notifications**

---

## 🔧 Debugging Notifications

### View FCM Token:

1. Run app from terminal: `flutter run`
2. Look for console output: `FCM Token: [your-token-here]`
3. Copy this token for manual testing

### Check if Notifications Are Working:

1. Open app
2. Wait 2-3 seconds for initialization
3. Console should show: `User granted notification permission`

### Manual Notification Testing (Advanced):

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select project: `fatt-3b2a1`
3. Cloud Messaging > Send test message
4. Paste FCM token
5. Send notification

---

## ❓ Troubleshooting

### Problem: No notifications appearing

**Solution:**

- Check Android Settings > Apps > fatt > Notifications (ensure enabled)
- Check internet connection
- Reinstall app and allow permissions

### Problem: Notification appears but no sound/vibration

**Solution:**

- Check phone is not in silent/DND mode
- Android Settings > Apps > fatt > Notifications > Sound/Vibration

### Problem: Notification doesn't open app

**Solution:**

- This is normal in debug mode
- Build release APK for full functionality: `flutter build apk --release`

### Problem: Duplicate notifications

**Solution:**

- This can happen with local + FCM notifications
- It's normal for testing, can be adjusted in code

---

## 📝 Next Steps

### Customize Notification Behavior:

Edit `lib/services/notification_service.dart`:

```dart
// Change notification sound
playSound: false  // Disable sound

// Change vibration
enableVibration: false  // Disable vibration

// Change notification color
android:resource="@android:color/holo_red_dark"
```

### Add Navigation on Tap:

Currently notifications just open the app. You can add custom navigation in:

```dart
void _onNotificationTap(NotificationResponse response) {
  // Navigate to specific page based on payload
  // Example: Navigator.push(context, MaterialPageRoute(...))
}
```

---

## 🎉 Success Criteria

✅ App requests notification permission on first launch
✅ Low attendance triggers notification (below 75%)
✅ Attendance marked triggers notification to all students
✅ Notifications appear in background
✅ Notifications appear when app is closed
✅ Notifications can be tapped to open app
✅ Notifications show in Android notification bar
✅ Multiple notifications stack properly

---

## 📚 Documentation Files

- **NOTIFICATIONS_SETUP.md** - Detailed notification features and configuration
- **README_APP.md** - Complete app documentation
- **FIRESTORE_SETUP.md** - Firebase/Firestore configuration

---

**Happy Testing! 🚀**
