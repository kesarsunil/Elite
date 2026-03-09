import 'package:cloud_firestore/cloud_firestore.dart';
import 'sms_service.dart';

class LeaveService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SmsService _smsService = SmsService();

  /// Get student's absent records for a specific date
  Future<List<Map<String, dynamic>>> getStudentAbsentRecordsForDate(
    String studentEmail,
    String date,
  ) async {
    final absentRecords = <Map<String, dynamic>>[];

    // Get attendance records for specific date
    // Query for exact date match (yyyy-MM-dd format)
    final attendanceQuery = await _firestore
        .collection('attendance')
        .where('date', isEqualTo: date)
        .get();

    print('[DEBUG] Searching for absences on date: $date');
    print('[DEBUG] Found ${attendanceQuery.docs.length} attendance sessions');

    for (var doc in attendanceQuery.docs) {
      final data = doc.data();
      final students = List<Map<String, dynamic>>.from(data['students'] ?? []);

      print(
        '[DEBUG] Checking session: ${data['subject']} - ${data['timeSlot']}',
      );

      // Find student in this attendance session
      for (var student in students) {
        if (student['email'] == studentEmail) {
          final isPresent = student['present'] ?? false;
          final leaveApproved = student['leaveApproved'] ?? false;

          print(
            '[DEBUG] Student found - Present: $isPresent, Leave Approved: $leaveApproved',
          );

          // If student is absent and no leave approved
          if (!isPresent && !leaveApproved) {
            absentRecords.add({
              'attendanceId': doc.id,
              'date': data['date'],
              'subject': data['subject'],
              'timeSlot': data['timeSlot'],
              'facultyEmail': data['facultyEmail'],
              'facultyName': data['facultyName'],
            });
            print('[DEBUG] Added absence record for ${data['subject']}');
          }
          break;
        }
      }
    }

    print('[DEBUG] Total absences found: ${absentRecords.length}');
    return absentRecords;
  }

  /// Get student's absent records for a date range (fromDate to toDate inclusive)
  Future<List<Map<String, dynamic>>> getStudentAbsentRecordsForDateRange(
    String studentEmail,
    String fromDate,
    String toDate,
  ) async {
    final absentRecords = <Map<String, dynamic>>[];

    final attendanceQuery = await _firestore
        .collection('attendance')
        .where('date', isGreaterThanOrEqualTo: fromDate)
        .where('date', isLessThanOrEqualTo: toDate)
        .get();

    for (var doc in attendanceQuery.docs) {
      final data = doc.data();
      final students = List<Map<String, dynamic>>.from(data['students'] ?? []);

      for (var student in students) {
        if (student['email'] == studentEmail) {
          final isPresent = student['present'] ?? false;
          final leaveApproved = student['leaveApproved'] ?? false;

          if (!isPresent && !leaveApproved) {
            absentRecords.add({
              'attendanceId': doc.id,
              'date': data['date'],
              'subject': data['subject'],
              'timeSlot': data['timeSlot'],
              'facultyEmail': data['facultyEmail'],
              'facultyName': data['facultyName'],
            });
          }
          break;
        }
      }
    }

    // Sort by date then timeSlot
    absentRecords.sort((a, b) {
      final cmp = (a['date'] as String).compareTo(b['date'] as String);
      if (cmp != 0) return cmp;
      return (a['timeSlot'] as String).compareTo(b['timeSlot'] as String);
    });

    return absentRecords;
  }

  /// Get student's absent records
  Future<List<Map<String, dynamic>>> getStudentAbsentRecords(
    String studentEmail,
  ) async {
    final absentRecords = <Map<String, dynamic>>[];

    // Get all attendance records
    final attendanceQuery = await _firestore
        .collection('attendance')
        .orderBy('date', descending: true)
        .limit(100) // Get last 100 attendance sessions
        .get();

    for (var doc in attendanceQuery.docs) {
      final data = doc.data();
      final students = List<Map<String, dynamic>>.from(data['students'] ?? []);

      // Find student in this attendance session
      for (var student in students) {
        if (student['email'] == studentEmail) {
          final isPresent = student['present'] ?? false;
          final leaveApproved = student['leaveApproved'] ?? false;

          // If student is absent and no leave approved
          if (!isPresent && !leaveApproved) {
            absentRecords.add({
              'attendanceId': doc.id,
              'date': data['date'],
              'subject': data['subject'],
              'timeSlot': data['timeSlot'],
              'facultyEmail': data['facultyEmail'],
              'facultyName': data['facultyName'],
            });
          }
          break;
        }
      }
    }

    return absentRecords;
  }

  /// Apply for leave (medical or on-duty) for specific absent classes
  Future<void> applyLeave({
    required String type, // 'medical' or 'onduty'
    required String studentEmail,
    required String studentName,
    required List<Map<String, dynamic>>
    absentClasses, // List of absent class details
    required String reason,
    String? proofUrl,
  }) async {
    // Create a leave application for each absent class
    for (var absentClass in absentClasses) {
      await _firestore.collection('leaveApplications').add({
        'type': type,
        'studentEmail': studentEmail,
        'studentName': studentName,
        'date': absentClass['date'],
        'subject': absentClass['subject'],
        'timeSlot': absentClass['timeSlot'],
        'facultyEmail': absentClass['facultyEmail'],
        'facultyName': absentClass['facultyName'],
        'attendanceId': absentClass['attendanceId'],
        'reason': reason,
        'proofUrl': proofUrl ?? '',
        'status': 'pending', // pending, approved, rejected
        'appliedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Get all pending applications for a specific faculty
  Stream<QuerySnapshot> getPendingApplicationsForFaculty(String facultyEmail) {
    return _firestore
        .collection('leaveApplications')
        .where('facultyEmail', isEqualTo: facultyEmail)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  /// Check if a faculty has any classes on a specific date
  Future<bool> facultyHasClassesOnDate(String facultyEmail, String date) async {
    // Parse date to get day name
    final dateTime = DateTime.parse(date);
    final dayName = _getDayName(dateTime.weekday);

    // Check if faculty has any schedule for this day
    final schedulesQuery = await _firestore
        .collection('schedules')
        .where('facultyEmail', isEqualTo: facultyEmail)
        .where('day', isEqualTo: dayName)
        .limit(1)
        .get();

    return schedulesQuery.docs.isNotEmpty;
  }

  /// Get all applications for a student
  Stream<QuerySnapshot> getApplicationsForStudent(String studentEmail) {
    return _firestore
        .collection('leaveApplications')
        .where('studentEmail', isEqualTo: studentEmail)
        .snapshots();
  }

  /// Approve leave application and mark attendance for the specific class
  Future<void> approveLeave(
    String applicationId,
    String attendanceId,
    String studentEmail,
  ) async {
    print('[DEBUG] Approving leave application $applicationId');

    // Get application details before updating
    final appDoc = await _firestore
        .collection('leaveApplications')
        .doc(applicationId)
        .get();

    final appData = appDoc.data();
    final studentName = appData?['studentName'] ?? '';
    final date = appData?['date'] ?? '';

    // Update application status
    await _firestore.collection('leaveApplications').doc(applicationId).update({
      'status': 'approved',
      'approvedAt': FieldValue.serverTimestamp(),
    });

    // Get the specific attendance document
    final attendanceDoc = await _firestore
        .collection('attendance')
        .doc(attendanceId)
        .get();

    if (!attendanceDoc.exists) {
      print('[ERROR] Attendance document not found');
      return;
    }

    final data = attendanceDoc.data()!;
    final students = List<Map<String, dynamic>>.from(data['students'] ?? []);

    // Find and update student's attendance
    for (var student in students) {
      if (student['email'] == studentEmail) {
        student['present'] = true;
        student['leaveApproved'] = true;
        print(
          '[DEBUG] Updated ${data['subject']} at ${data['timeSlot']} - Absent to Present',
        );
        break;
      }
    }

    // Update the attendance document
    await attendanceDoc.reference.update({'students': students});
    print('[DEBUG] Leave approved and attendance updated!');

    // Get student's mobile number and send SMS
    try {
      final studentQuery = await _firestore
          .collection('students')
          .where('email', isEqualTo: studentEmail)
          .limit(1)
          .get();

      if (studentQuery.docs.isNotEmpty) {
        final studentData = studentQuery.docs.first.data();
        final mobile = studentData['mobile'] ?? '';

        if (mobile.isNotEmpty) {
          final message = _smsService.getApprovalMessage(studentName, date);
          await _smsService.sendSms(mobile, message);
          print('[DEBUG] SMS sent to student: $mobile');
        } else {
          print('[ERROR] No mobile number found for student');
        }
      }
    } catch (e) {
      print('[ERROR] Failed to send SMS: $e');
      // Don't throw error - SMS is optional
    }
  }

  /// Reject leave application
  Future<void> rejectLeave(String applicationId, String reason) async {
    // Get application details before updating
    final appDoc = await _firestore
        .collection('leaveApplications')
        .doc(applicationId)
        .get();

    final appData = appDoc.data();
    final studentEmail = appData?['studentEmail'] ?? '';
    final studentName = appData?['studentName'] ?? '';
    final date = appData?['date'] ?? '';

    await _firestore.collection('leaveApplications').doc(applicationId).update({
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
      'rejectionReason': reason,
    });

    // Get student's mobile number and send SMS
    try {
      final studentQuery = await _firestore
          .collection('students')
          .where('email', isEqualTo: studentEmail)
          .limit(1)
          .get();

      if (studentQuery.docs.isNotEmpty) {
        final studentData = studentQuery.docs.first.data();
        final mobile = studentData['mobile'] ?? '';

        if (mobile.isNotEmpty) {
          final message = _smsService.getRejectionMessage(
            studentName,
            date,
            reason,
          );
          await _smsService.sendSms(mobile, message);
          print('[DEBUG] Rejection SMS sent to student: $mobile');
        } else {
          print('[ERROR] No mobile number found for student');
        }
      }
    } catch (e) {
      print('[ERROR] Failed to send rejection SMS: $e');
      // Don't throw error - SMS is optional
    }
  }

  /// Helper method to get day name from weekday number
  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return '';
    }
  }
}
