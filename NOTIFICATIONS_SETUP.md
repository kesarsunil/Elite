# Push Notifications Setup Guide

This app now supports push notifications that appear **outside the app**, even when it's closed - just like Amazon or Moodle notifications!

## 🔔 Features

### Automatic Notifications:

1. **Low Attendance Alerts** ⚠️
   - Students receive notifications when attendance falls below 75%
   - Shows which faculty and current percentage
   - Appears when student opens their attendance page

2. **Attendance Marked** ✅
   - All students get notified when faculty marks attendance
   - Works even if app is closed
   - Can tap notification to open the app

## 📱 How It Works

### For Students:

- **In-App**: See warnings and attendance on screen
- **Notifications**: Get alerts in notification bar (even when app is closed)
- **Tap**: Tap notification to open the app

### For Faculty:

- When you save attendance, all students receive a notification
- They'll see "Attendance Marked" message outside the app

## 🛠️ Technical Setup

### Android Permissions:

The app automatically requests these permissions:

- `POST_NOTIFICATIONS` - Show notifications
- `VIBRATE` - Vibrate on notification
- `RECEIVE_BOOT_COMPLETED` - Keep notifications active after reboot
- `INTERNET` - Required for Firebase Cloud Messaging

### First Launch:

1. When you first open the app, it will ask for notification permission
2. Click "Allow" to receive notifications
3. Notifications will work in:
   - **Foreground** (app is open)
   - **Background** (app is minimized)
   - **Terminated** (app is completely closed)

## 📊 Notification Types

### 1. Low Attendance Warning

```
Title: Low Attendance Alert! ⚠️
Body: Dear [Student Name], your attendance with [Faculty Name]
      is [XX]%. Minimum required: 75%
```

### 2. Attendance Marked

```
Title: ✅ Attendance Marked
Body: [Faculty Name] has marked attendance for today
```

## 🔧 Customization

### Change Notification Sound/Vibration:

Edit in `lib/services/notification_service.dart`:

```dart
const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
  'high_importance_channel',
  'High Importance Notifications',
  playSound: true,  // Change to false to disable sound
  enableVibration: true,  // Change to false to disable vibration
);
```

### Change Notification Icon:

1. Add your icon to `android/app/src/main/res/mipmap-*/`
2. Update in `android/app/src/main/AndroidManifest.xml`:

```xml
<meta-data
    android:name="com.google.firebase.messaging.default_notification_icon"
    android:resource="@mipmap/your_icon_name" />
```

## 🧪 Testing Notifications

### Test Low Attendance:

1. Login as HOD and add a student
2. Login as faculty and mark attendance (mark student absent multiple times)
3. Login as student and view attendance
4. You'll see notifications in the notification bar!

### Test Attendance Marked:

1. Login as faculty
2. Take attendance and save
3. Check notification bar - notification appears immediately
4. Works even if app is closed!

## 📝 Firebase Cloud Messaging (FCM)

### FCM Token:

- Each device gets a unique FCM token
- Token is printed in console on app start: `FCM Token: [your-token]`
- Use this token to send custom notifications from Firebase Console

### Send Custom Notifications:

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project: `fatt-3b2a1`
3. Navigate to: **Engage > Messaging**
4. Click **Create your first campaign**
5. Select **Firebase Notification messages**
6. Enter notification title and text
7. Choose target: **All users** or paste specific FCM token

## 🔒 Security Notes

- Notifications use Firebase Cloud Messaging (FCM)
- All data is encrypted in transit
- No sensitive data is sent in notifications (only attendance percentage)
- Student emails are shortened to names in notifications

## 🐛 Troubleshooting

### Notifications not appearing?

1. **Check permissions**: Go to Android Settings > Apps > fatt > Notifications > Ensure enabled
2. **Check FCM token**: Run app and check console for FCM token
3. **Check internet**: Notifications require internet connection
4. **Reinstall app**: Sometimes helps reset notification permissions

### Notifications appearing twice?

- This is normal! One from local notification, one from FCM
- Can be adjusted in `notification_service.dart`

### No sound/vibration?

- Check Android Settings > Apps > fatt > Notifications > Sound/Vibration enabled
- Check phone is not in silent/DND mode

## 📚 Additional Resources

- [Firebase Cloud Messaging Documentation](https://firebase.google.com/docs/cloud-messaging)
- [Flutter Local Notifications Plugin](https://pub.dev/packages/flutter_local_notifications)
- [Firebase Messaging Plugin](https://pub.dev/packages/firebase_messaging)

## 🎯 Future Enhancements

Possible additions:

- Daily attendance summary notifications
- Reminder notifications for students to check attendance
- Faculty notifications when HOD adds new students
- Custom notification scheduling
- In-app notification history
