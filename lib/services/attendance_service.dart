import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AttendanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Take attendance for a class
  Future<String> createAttendanceSession(
    String facultyEmail,
    String facultyName,
    String subject,
    List<Map<String, dynamic>> studentAttendance,
    String timeSlot, // Add time slot parameter
  ) async {
    try {
      print('[DEBUG] Creating attendance session...');
      final now = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(now);
      final docRef = await _firestore.collection('attendance').add({
        'facultyEmail': facultyEmail,
        'facultyName': facultyName,
        'subject': subject,
        'timeSlot': timeSlot, // Store time slot
        'date': dateStr, // Store as yyyy-MM-dd format
        'timestamp': FieldValue.serverTimestamp(),
        'students': studentAttendance,
      });
      print('[DEBUG] Attendance saved with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      print('[ERROR] Error creating attendance: $e');
      rethrow;
    }
  }

  // Update attendance (within 24 hours)
  Future<void> updateAttendance(
    String attendanceId,
    List<Map<String, dynamic>> studentAttendance,
  ) async {
    try {
      print('[DEBUG] Updating attendance session...');
      await _firestore.collection('attendance').doc(attendanceId).update({
        'students': studentAttendance,
        'lastModified': DateTime.now().toIso8601String(),
      });
      print('[DEBUG] Attendance updated successfully');
    } catch (e) {
      print('[ERROR] Error updating attendance: $e');
      rethrow;
    }
  }

  // Get attendance sessions by faculty
  Stream<List<Map<String, dynamic>>> getAttendanceByFaculty(
    String facultyEmail,
  ) {
    return _firestore
        .collection('attendance')
        .where('facultyEmail', isEqualTo: facultyEmail)
        .snapshots()
        .map((snapshot) {
          var docs = snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList();
          // Sort by date in descending order
          docs.sort((a, b) {
            final dateA = DateTime.parse(a['date'] ?? '');
            final dateB = DateTime.parse(b['date'] ?? '');
            return dateB.compareTo(dateA);
          });
          return docs;
        });
  }

  // Get attendance for a specific student - grouped by faculty only
  Future<Map<String, dynamic>> getStudentAttendance(String studentEmail) async {
    try {
      // Get all attendance records
      final allAttendance = await _firestore.collection('attendance').get();

      Map<String, Map<String, int>> facultyAttendance = {};

      for (var doc in allAttendance.docs) {
        final data = doc.data();
        final facultyName = data['facultyName'] ?? 'Unknown';
        final students = List<Map<String, dynamic>>.from(
          data['students'] ?? [],
        );

        // Use only faculty name as key (removed subject)
        final key = facultyName;

        if (!facultyAttendance.containsKey(key)) {
          facultyAttendance[key] = {'present': 0, 'total': 0};
        }

        facultyAttendance[key]!['total'] =
            facultyAttendance[key]!['total']! + 1;

        for (var student in students) {
          if (student['email'] == studentEmail && student['present'] == true) {
            facultyAttendance[key]!['present'] =
                facultyAttendance[key]!['present']! + 1;
            break;
          }
        }
      }

      return facultyAttendance.map(
        (key, value) => MapEntry(key, {
          'present': value['present'],
          'total': value['total'],
          'percentage': ((value['present']! / value['total']!) * 100)
              .toStringAsFixed(1),
        }),
      );
    } catch (e) {
      print('[ERROR] Error getting student attendance: $e');
      return {};
    }
  }

  // Check if attendance can be edited (within 24 hours)
  bool canEditAttendance(String dateString) {
    try {
      final attendanceDate = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(attendanceDate);
      return difference.inHours < 24;
    } catch (e) {
      return false;
    }
  }

  // Delete attendance (if needed)
  Future<void> deleteAttendance(String attendanceId) async {
    try {
      await _firestore.collection('attendance').doc(attendanceId).delete();
      print('[DEBUG] Attendance deleted');
    } catch (e) {
      print('[ERROR] Error deleting attendance: $e');
      rethrow;
    }
  }

  // Get attendance sessions for today by faculty
  Stream<List<Map<String, dynamic>>> getTodayAttendanceByFaculty(
    String facultyEmail,
  ) {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _firestore
        .collection('attendance')
        .where('facultyEmail', isEqualTo: facultyEmail)
        .where(
          'timestamp',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
        )
        .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get detailed attendance history for a student with a specific faculty
  Future<List<Map<String, dynamic>>> getStudentDetailedAttendance(
    String studentEmail,
    String facultyName,
  ) async {
    try {
      final allAttendance = await _firestore
          .collection('attendance')
          .where('facultyName', isEqualTo: facultyName)
          .get();

      List<Map<String, dynamic>> detailedRecords = [];

      for (var doc in allAttendance.docs) {
        final data = doc.data();
        final students = List<Map<String, dynamic>>.from(
          data['students'] ?? [],
        );

        for (var student in students) {
          if (student['email'] == studentEmail) {
            detailedRecords.add({
              'date': data['date'] ?? '',
              'timeSlot': data['timeSlot'] ?? 'N/A',
              'present': student['present'] ?? false,
              'facultyName': data['facultyName'] ?? 'Unknown',
            });
            break;
          }
        }
      }

      // Sort by date descending
      detailedRecords.sort((a, b) {
        final dateA = DateTime.parse(a['date'] ?? '');
        final dateB = DateTime.parse(b['date'] ?? '');
        return dateB.compareTo(dateA);
      });

      return detailedRecords;
    } catch (e) {
      print('[ERROR] Error getting detailed attendance: $e');
      return [];
    }
  }
}
