import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

class FcmService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Your Firebase Cloud Messaging Server Key
  // Get this from: Firebase Console > Project Settings > Cloud Messaging > Server Key
  static const String _serverKey = 'YOUR_SERVER_KEY_HERE';
  static const String _fcmUrl = 'https://fcm.googleapis.com/fcm/send';

  /// Send push notification to specific student
  Future<void> sendPushNotificationToStudent({
    required String studentEmail,
    required String title,
    required String body,
  }) async {
    try {
      // Get student's FCM token from Firestore
      final tokenDoc = await _firestore
          .collection('studentTokens')
          .doc(studentEmail)
          .get();

      if (!tokenDoc.exists) {
        print('⚠️ No FCM token found for $studentEmail');
        return;
      }

      final fcmToken = tokenDoc.data()?['fcmToken'];
      if (fcmToken == null) {
        print('⚠️ FCM token is null for $studentEmail');
        return;
      }

      // Send FCM notification
      await _sendFcmMessage(token: fcmToken, title: title, body: body);

      print('✅ Sent FCM notification to $studentEmail');
    } catch (e) {
      print('❌ Error sending FCM notification to $studentEmail: $e');
    }
  }

  /// Send push notifications to multiple students
  Future<void> sendBulkNotifications({
    required List<Map<String, dynamic>> students,
    required String facultyName,
    required String className,
    required String timeSlot,
  }) async {
    print('📱 Sending FCM notifications to ${students.length} students...');

    for (var student in students) {
      final isPresent = student['present'] ?? false;
      final emoji = isPresent ? '✅' : '❌';
      final status = isPresent ? 'Present' : 'Absent';

      final title = '$emoji Attendance: $status';
      final body =
          '$className by $facultyName\n'
          'Time: $timeSlot\n'
          'Status: You were marked $status';

      await sendPushNotificationToStudent(
        studentEmail: student['email'],
        title: title,
        body: body,
      );

      // Small delay to avoid rate limiting
      await Future.delayed(const Duration(milliseconds: 100));
    }

    print('✅ All FCM notifications sent!');
  }

  /// Internal method to send FCM message via HTTP
  Future<void> _sendFcmMessage({
    required String token,
    required String title,
    required String body,
  }) async {
    // Check if server key is configured
    if (_serverKey == 'YOUR_SERVER_KEY_HERE') {
      print('');
      print('❌❌❌ CRITICAL ERROR ❌❌❌');
      print('⚠️  FCM Server Key NOT configured!');
      print('📝 Please follow these steps:');
      print('   1. Open: GET_SERVER_KEY.md');
      print('   2. Get your Firebase server key');
      print('   3. Update lib/services/fcm_service.dart line 10');
      print('❌ Notifications will NOT work on sleeping phones without this!');
      print('');
      return;
    }

    try {
      print('📡 Sending FCM request to: $_fcmUrl');

      final response = await http.post(
        Uri.parse(_fcmUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$_serverKey',
        },
        body: jsonEncode({
          'to': token,
          'priority': 'high',
          'notification': {
            'title': title,
            'body': body,
            'sound': 'default',
            'badge': '1',
            'android_channel_id': 'high_importance_channel',
          },
          'data': {
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            'type': 'attendance',
            'title': title,
            'body': body,
          },
          'android': {
            'priority': 'high',
            'notification': {
              'channel_id': 'high_importance_channel',
              'sound': 'default',
              'priority': 'high',
              'visibility': 'public',
            },
          },
        }),
      );

      if (response.statusCode == 200) {
        print('📤 ✅ FCM message sent successfully!');
        final responseData = jsonDecode(response.body);
        print('   Response: $responseData');
      } else if (response.statusCode == 401) {
        print('❌ ERROR 401: Invalid Server Key!');
        print('   Please check your FCM server key in fcm_service.dart');
        print('   Response: ${response.body}');
      } else if (response.statusCode == 404) {
        print('❌ ERROR 404: FCM API not found!');
        print('   Make sure Cloud Messaging API is enabled');
        print('   Response: ${response.body}');
      } else {
        print('⚠️ FCM response code: ${response.statusCode}');
        print('   Response body: ${response.body}');
      }
    } catch (e) {
      print('❌ Error sending FCM message: $e');
      print('   Make sure you have internet connection');
    }
  }
}
