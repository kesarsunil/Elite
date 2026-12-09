import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

// Background message handler - must be top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase for background handler
  await Firebase.initializeApp();

  if (kDebugMode) {
    print('🔔 Background message: ${message.notification?.title}');
  }

  // Show notification even when app is in background/terminated
  final FlutterLocalNotificationsPlugin localNotifications =
      FlutterLocalNotificationsPlugin();

  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'high_importance_channel',
    'High Importance Notifications',
    channelDescription: 'This channel is used for important notifications.',
    importance: Importance.max,
    priority: Priority.high,
    ticker: 'ticker',
    playSound: true,
    enableVibration: true,
    enableLights: true,
    icon: '@mipmap/ic_launcher',
    ongoing: false,
    autoCancel: true,
    showWhen: true,
  );

  const NotificationDetails notificationDetails = NotificationDetails(
    android: androidDetails,
  );

  await localNotifications.show(
    message.hashCode,
    message.notification?.title ?? 'Notification',
    message.notification?.body ?? '',
    notificationDetails,
    payload: message.data.toString(),
  );

  if (kDebugMode) {
    print('📱 Delivered notification: ${message.notification?.title}');
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Initialize notification service
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Request notification permissions
      NotificationSettings settings = await _firebaseMessaging
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
            provisional: false,
          );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        if (kDebugMode) {
          print('User granted notification permission');
        }
      } else {
        if (kDebugMode) {
          print('User declined or has not accepted notification permission');
        }
      }

      // Initialize local notifications for Android
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      // Create notification channel for Android
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'high_importance_channel',
        'High Importance Notifications',
        description: 'This channel is used for important notifications.',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        showBadge: true,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      // Request runtime notification permission on Android 13+
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();

      // Set background message handler
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle notification taps when app is in background
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // Get FCM token
      String? token = await _firebaseMessaging.getToken();
      if (kDebugMode) {
        print('FCM Token: $token');
      }

      // Listen to token refresh
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        if (kDebugMode) {
          print('FCM Token refreshed: $newToken');
        }
      });

      _initialized = true;
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing notifications: $e');
      }
    }
  }

  /// Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) {
    if (kDebugMode) {
      print('Foreground message received: ${message.notification?.title}');
    }

    // Show local notification
    if (message.notification != null) {
      _showLocalNotification(
        title: message.notification!.title ?? 'Notification',
        body: message.notification!.body ?? '',
        payload: message.data.toString(),
      );
    }
  }

  /// Handle notification tap
  void _handleNotificationTap(RemoteMessage message) {
    if (kDebugMode) {
      print('Notification tapped: ${message.notification?.title}');
    }
    // You can add navigation logic here based on message.data
  }

  /// Handle local notification tap
  void _onNotificationTap(NotificationResponse response) {
    if (kDebugMode) {
      print('Local notification tapped: ${response.payload}');
    }
    // You can add navigation logic here based on payload
  }

  /// Show local notification with custom ID and full expanded text
  Future<void> _showLocalNotification({
    int? id,
    required String title,
    required String body,
    String? payload,
  }) async {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          channelDescription:
              'This channel is used for important notifications.',
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'ticker',
          playSound: true,
          enableVibration: true,
          enableLights: true,
          icon: '@mipmap/ic_launcher',
          ongoing: false,
          autoCancel: true,
          showWhen: true,
          visibility: NotificationVisibility.public,
          styleInformation: BigTextStyleInformation(
            body,
            contentTitle: title,
            htmlFormatBigText: false,
            htmlFormatContentTitle: false,
          ),
        );

    final NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    final notifId = id ?? (DateTime.now().microsecondsSinceEpoch % 100000000);

    await _localNotifications.show(
      notifId,
      title,
      body,
      notificationDetails,
      payload: payload,
    );

    if (kDebugMode) {
      print('📱 Delivered notification (ID: $notifId): $title');
    }
  }

  /// Send low attendance alert (< 75%) warning the student to attend classes
  Future<void> sendLowAttendanceWarningNotification({
    required String studentName,
    required String courseName,
    required String courseCode,
    required double percentage,
    int neededClasses = 0,
    int? notificationId,
  }) async {
    final title =
        '⚠️ Low Attendance Alert: $courseName (${percentage.toStringAsFixed(1)}%)';
    final neededText = neededClasses > 0
        ? 'You need $neededClasses more classes without missing to reach 75%.\n'
        : 'Your attendance is currently below the mandatory 75%.\n';

    final body =
        'Alert: You have less than 75% in $courseName ($courseCode)!\n'
        'Current Attendance: ${percentage.toStringAsFixed(1)}%\n'
        '$neededText'
        '👉 Please go to that class to avoid debarment!';

    final id = notificationId ?? (courseCode.hashCode.abs() % 100000);

    await _showLocalNotification(
      id: id,
      title: title,
      body: body,
      payload: 'low_attendance_$courseCode',
    );
  }

  /// Send attendance notification (backwards compatible)
  Future<void> sendAttendanceNotification({
    required String studentName,
    required String facultyName,
    required double percentage,
    int neededClasses = 0,
    String? courseCode,
    int? id,
  }) async {
    final code = courseCode ?? facultyName;
    await sendLowAttendanceWarningNotification(
      studentName: studentName,
      courseName: facultyName,
      courseCode: code,
      percentage: percentage,
      neededClasses: neededClasses,
      notificationId: id,
    );
  }

  /// Send individual attendance marked notification
  Future<void> sendAttendanceMarkedNotification({
    required String studentName,
    required String facultyName,
    required String className,
    required String timeSlot,
    required bool isPresent,
  }) async {
    String emoji = isPresent ? '✅' : '❌';
    String status = isPresent ? 'Present' : 'Absent';
    String title = '$emoji Attendance: $status';
    String body =
        '$className by $facultyName\nTime: $timeSlot\nStatus: You were marked $status';

    await _showLocalNotification(
      id: className.hashCode.abs() % 100000,
      title: title,
      body: body,
      payload: 'attendance_status',
    );
  }

  /// Send SIS portal attendance update notification for a specific student
  Future<void> sendSisAttendanceUpdateNotification({
    required String studentName,
    required String courseName,
    required String courseCode,
    required String status, // 'Present', 'Absent', 'On Duty'
    required String timeSlot,
    String? facultyName,
    String? date,
  }) async {
    final isPresent = status.toLowerCase().contains('present');
    final isAbsent = status.toLowerCase().contains('absent');
    final emoji = isPresent ? '✅' : (isAbsent ? '❌' : 'ℹ️');

    final title = '$emoji $status in $courseName';

    final facultyLine = (facultyName != null &&
            facultyName.isNotEmpty &&
            facultyName != 'Unknown')
        ? 'Sir/Faculty: $facultyName\n'
        : '';
    final timeLine = (timeSlot.isNotEmpty) ? 'Time/Slot: $timeSlot\n' : '';
    final dateLine = (date != null && date.isNotEmpty) ? 'Date: $date\n' : '';

    final body =
        '$courseName ($courseCode)\n$facultyLine$timeLine${dateLine}Status: You were marked $status';

    await _showLocalNotification(
      id: courseCode.hashCode.abs() % 100000,
      title: title,
      body: body,
      payload: 'sis_attendance_update',
    );
  }

  /// Send general notification
  Future<void> sendNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _showLocalNotification(title: title, body: body, payload: payload);
  }

  /// Get FCM token
  Future<String?> getToken() async {
    return await _firebaseMessaging.getToken();
  }

  /// Subscribe to topic
  Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
  }
}
