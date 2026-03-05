import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class TokenService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Save student's FCM token to Firestore
  Future<void> saveStudentToken(String studentEmail) async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _firestore.collection('studentTokens').doc(studentEmail).set({
          'email': studentEmail,
          'fcmToken': token,
          'lastUpdated': FieldValue.serverTimestamp(),
          'platform': 'android',
        }, SetOptions(merge: true));
        print('✅ Saved FCM token for $studentEmail');
      }
    } catch (e) {
      print('❌ Error saving token: $e');
    }
  }

  /// Create notification document for each student (to be processed by Cloud Function)
  Future<void> createAttendanceNotifications({
    required List<Map<String, dynamic>> students,
    required String facultyName,
    required String className,
    required String timeSlot,
  }) async {
    try {
      final batch = _firestore.batch();

      for (var student in students) {
        final notificationRef = _firestore
            .collection('pendingNotifications')
            .doc();
        final isPresent = student['present'] ?? false;

        batch.set(notificationRef, {
          'studentEmail': student['email'],
          'studentName': student['name'],
          'title': isPresent ? '✅ Attendance: Present' : '❌ Attendance: Absent',
          'body':
              '$className by $facultyName\nTime: $timeSlot\nStatus: You were marked ${isPresent ? "Present" : "Absent"}',
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
          'isPresent': isPresent,
          'facultyName': facultyName,
          'className': className,
          'timeSlot': timeSlot,
        });
      }

      await batch.commit();
      print('✅ Created ${students.length} notification documents');
    } catch (e) {
      print('❌ Error creating notifications: $e');
    }
  }

  /// Listen for pending notifications for this student
  Stream<QuerySnapshot> listenForNotifications(String studentEmail) {
    return _firestore
        .collection('pendingNotifications')
        .where('studentEmail', isEqualTo: studentEmail)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  /// Mark notification as delivered
  Future<void> markNotificationDelivered(String notificationId) async {
    try {
      await _firestore
          .collection('pendingNotifications')
          .doc(notificationId)
          .update({'status': 'delivered'});
    } catch (e) {
      print('❌ Error marking notification as delivered: $e');
    }
  }

  /// Delete student token on logout
  Future<void> removeStudentToken(String studentEmail) async {
    try {
      await _firestore.collection('studentTokens').doc(studentEmail).delete();
      print('✅ Removed FCM token for $studentEmail');
    } catch (e) {
      print('❌ Error removing token: $e');
    }
  }
}
