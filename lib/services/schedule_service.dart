import 'package:cloud_firestore/cloud_firestore.dart';

class ScheduleService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Add a class schedule for faculty
  Future<String> addClassSchedule({
    required String facultyEmail,
    required String facultyName,
    required String className,
    required String dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    try {
      final docRef = await _firestore.collection('schedules').add({
        'facultyEmail': facultyEmail,
        'facultyName': facultyName,
        'className': className,
        'dayOfWeek': dayOfWeek,
        'startTime': startTime,
        'endTime': endTime,
        'timeSlot': '$startTime - $endTime',
        'createdAt': DateTime.now().toIso8601String(),
        'timestamp': FieldValue.serverTimestamp(),
      });
      print('✅ Schedule added with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      print('❌ Error adding schedule: $e');
      rethrow;
    }
  }

  // Get all schedules for a faculty
  Stream<List<Map<String, dynamic>>> getSchedulesForFaculty(
    String facultyEmail,
  ) {
    return _firestore
        .collection('schedules')
        .where('facultyEmail', isEqualTo: facultyEmail)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get all schedules for a faculty (no day filter)
  Future<List<Map<String, dynamic>>> getAllSchedulesForFaculty(
    String facultyEmail,
  ) async {
    try {
      print('🔍 Querying ALL schedules for facultyEmail=$facultyEmail');

      final snapshot = await _firestore
          .collection('schedules')
          .where('facultyEmail', isEqualTo: facultyEmail)
          .get();

      final schedules = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();
      print('📊 Query returned ${schedules.length} total schedule(s)');

      return schedules;
    } catch (e) {
      print('❌ Error getting schedules: $e');
      return [];
    }
  }

  // Get schedules for a specific day
  Future<List<Map<String, dynamic>>> getSchedulesForFacultyByDay(
    String facultyEmail,
    String dayOfWeek,
  ) async {
    try {
      print(
        '🔍 Querying schedules: facultyEmail=$facultyEmail, day=$dayOfWeek',
      );

      final snapshot = await _firestore
          .collection('schedules')
          .where('facultyEmail', isEqualTo: facultyEmail)
          .where('dayOfWeek', isEqualTo: dayOfWeek)
          .get();

      final schedules = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();
      print('📊 Query returned ${schedules.length} schedule(s)');

      return schedules;
    } catch (e) {
      print('❌ Error getting schedules: $e');
      return [];
    }
  }

  // Get all schedules (for students to view full timetable)
  Future<List<Map<String, dynamic>>> getAllSchedules() async {
    try {
      final snapshot = await _firestore.collection('schedules').get();
      return snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      return [];
    }
  }

  // Delete a schedule
  Future<void> deleteSchedule(String scheduleId) async {
    try {
      await _firestore.collection('schedules').doc(scheduleId).delete();
      print('✅ Schedule deleted');
    } catch (e) {
      print('❌ Error deleting schedule: $e');
      rethrow;
    }
  }

  // Update a schedule
  Future<void> updateSchedule(
    String scheduleId, {
    String? className,
    String? dayOfWeek,
    String? startTime,
    String? endTime,
  }) async {
    try {
      Map<String, dynamic> updates = {};
      if (className != null) updates['className'] = className;
      if (dayOfWeek != null) updates['dayOfWeek'] = dayOfWeek;
      if (startTime != null) updates['startTime'] = startTime;
      if (endTime != null) updates['endTime'] = endTime;
      if (startTime != null && endTime != null) {
        updates['timeSlot'] = '$startTime - $endTime';
      }

      await _firestore.collection('schedules').doc(scheduleId).update(updates);
      print('✅ Schedule updated');
    } catch (e) {
      print('❌ Error updating schedule: $e');
      rethrow;
    }
  }
}
