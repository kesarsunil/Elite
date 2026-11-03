import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/attendance_service.dart';
import '../services/notification_service.dart';
import '../services/schedule_service.dart';
import '../services/token_service.dart';
import '../services/fcm_service.dart';

class TakeAttendancePage extends StatefulWidget {
  final Map<String, dynamic> facultyData;

  const TakeAttendancePage({super.key, required this.facultyData});

  @override
  State<TakeAttendancePage> createState() => _TakeAttendancePageState();
}

class _TakeAttendancePageState extends State<TakeAttendancePage> {
  final AuthService _authService = AuthService();
  final AttendanceService _attendanceService = AttendanceService();
  final NotificationService _notificationService = NotificationService();
  final ScheduleService _scheduleService = ScheduleService();
  final TokenService _tokenService = TokenService();
  final FcmService _fcmService = FcmService();

  List<Map<String, dynamic>> _students = [];
  Map<String, bool> _attendance = {};
  bool _isLoading = true;
  bool _isSaving = false;
  int? _selectedScheduleIndex;
  List<Map<String, dynamic>> _todaySchedules = [];

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _loadTodaySchedules();
  }

  Future<void> _loadTodaySchedules() async {
    try {
      print(
        '📅 Loading ALL schedules for ${widget.facultyData['name']} (${widget.facultyData['email']})',
      );

      final allSchedules = await _scheduleService.getAllSchedulesForFaculty(
        widget.facultyData['email'],
      );

      print(
        '✅ Found ${allSchedules.length} total schedule(s) for this faculty',
      );
      for (var schedule in allSchedules) {
        print(
          '   - [${schedule['dayOfWeek']}] ${schedule['className']}: ${schedule['timeSlot']}',
        );
      }

      setState(() {
        _todaySchedules = allSchedules;
        if (_todaySchedules.isNotEmpty) {
          _selectedScheduleIndex = 0;
        }
      });
    } catch (e) {
      print('❌ Error loading schedules: $e');
    }
  }

  Future<void> _loadStudents() async {
    try {
      final students = await _authService.getAllStudents().first;
      setState(() {
        _students = students;
        // Initialize all as absent
        for (var student in students) {
          _attendance[student['email']] = false;
        }
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading students: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveAttendance() async {
    if (_selectedScheduleIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a class schedule'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      List<Map<String, dynamic>> studentAttendance = [];
      for (var student in _students) {
        studentAttendance.add({
          'email': student['email'],
          'name': student['name'],
          'present': _attendance[student['email']] ?? false,
        });
      }

      final selectedSchedule = _todaySchedules[_selectedScheduleIndex!];
      final actualTimeSlot = selectedSchedule['timeSlot'] as String;
      final className = selectedSchedule['className'] ?? widget.facultyData['name'];

      // Use faculty name as subject (no separate subject field)
      final sessionId = await _attendanceService.createAttendanceSession(
        widget.facultyData['email'],
        widget.facultyData['name'],
        widget.facultyData['name'], // Use faculty name as subject
        studentAttendance,
        actualTimeSlot,
      );

      final isOffline = sessionId.startsWith('local_');

      if (!isOffline) {
        try {
          // ⚡ Send FCM push notifications (works even when phone is asleep)
          print(
            '🔔 Sending FCM push notifications to ${studentAttendance.length} students...',
          );

          await _fcmService.sendBulkNotifications(
            students: studentAttendance,
            facultyName: widget.facultyData['name'],
            className: className,
            timeSlot: actualTimeSlot,
          );

          // Create notification documents in Firestore (backup method)
          await _tokenService.createAttendanceNotifications(
            students: studentAttendance,
            facultyName: widget.facultyData['name'],
            className: className,
            timeSlot: actualTimeSlot,
          );
        } catch (e) {
          print('Error sending live notifications: $e');
        }
      }

      // Show a single confirmation notification to the faculty
      final presentCount =
          studentAttendance.where((s) => s['present'] == true).length;
          
      final titleMsg = isOffline ? '💾 Saved Offline' : '✅ Attendance Submitted';
      final bodyMsg = isOffline 
          ? 'Will sync when network returns.\n$className · $presentCount/${studentAttendance.length} present' 
          : '$className · $presentCount/${studentAttendance.length} present\nTime: $actualTimeSlot';

      await _notificationService.sendNotification(
        title: titleMsg,
        body: bodyMsg,
        payload: 'attendance_submitted',
      );
      print(isOffline ? '💾 Attendance saved offline' : '✅ Attendance saved and faculty notified!');

      if (mounted) {
        if (isOffline) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No Network! Attendance saved offline and will sync automatically.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
        Navigator.pop(context, {
          'className': className,
          'timeSlot': actualTimeSlot,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving attendance: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _markAllPresent() {
    setState(() {
      for (var key in _attendance.keys) {
        _attendance[key] = true;
      }
    });
  }

  void _markAllAbsent() {
    setState(() {
      for (var key in _attendance.keys) {
        _attendance[key] = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final presentCount = _attendance.values.where((present) => present).length;
    final totalCount = _students.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Take Attendance'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoading)
            IconButton(
              icon: const Icon(Icons.check_circle),
              tooltip: 'Mark All Present',
              onPressed: _markAllPresent,
            ),
          if (!_isLoading)
            IconButton(
              icon: const Icon(Icons.cancel),
              tooltip: 'Mark All Absent',
              onPressed: _markAllAbsent,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.green.shade50,
                  child: Column(
                    children: [
                      // Time Slot Selection
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green),
                        ),
                        child: _todaySchedules.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: Text(
                                  'No classes scheduled. Contact Admin to add schedule.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.orange,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : Row(
                                children: [
                                  const Icon(
                                    Icons.access_time,
                                    color: Colors.green,
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'Class:',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: DropdownButton<int>(
                                      value: _selectedScheduleIndex,
                                      isExpanded: true,
                                      underline: Container(),
                                      items: _todaySchedules.asMap().entries.map((entry) {
                                        int index = entry.key;
                                        var schedule = entry.value;
                                        return DropdownMenuItem<int>(
                                          value: index,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${schedule['dayOfWeek']} - ${schedule['className'] ?? 'Class'}',
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                schedule['timeSlot'],
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (int? newValue) {
                                        if (newValue != null) {
                                          setState(() {
                                            _selectedScheduleIndex = newValue;
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatCard(
                            'Present',
                            presentCount.toString(),
                            Colors.green,
                          ),
                          _buildStatCard(
                            'Absent',
                            (totalCount - presentCount).toString(),
                            Colors.red,
                          ),
                          _buildStatCard(
                            'Total',
                            totalCount.toString(),
                            Colors.blue,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _students.isEmpty
                      ? const Center(child: Text('No students found'))
                      : ListView.builder(
                          itemCount: _students.length,
                          padding: const EdgeInsets.all(16),
                          itemBuilder: (context, index) {
                            final student = _students[index];
                            final email = student['email'];
                            final isPresent = _attendance[email] ?? false;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 2,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isPresent
                                      ? Colors.green
                                      : Colors.red.shade300,
                                  child: Text(
                                    student['name']?[0].toUpperCase() ?? 'S',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                title: Text(
                                  student['name'] ?? 'Unknown',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(email),
                                trailing: Switch(
                                  value: isPresent,
                                  activeColor: Colors.green,
                                  onChanged: (value) {
                                    setState(() {
                                      _attendance[email] = value;
                                    });
                                  },
                                ),
                                onTap: () {
                                  setState(() {
                                    _attendance[email] = !isPresent;
                                  });
                                },
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: (_isSaving || _todaySchedules.isEmpty)
                          ? null
                          : _saveAttendance,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : (_todaySchedules.isEmpty
                                  ? 'No Schedule Available'
                                  : 'Save Attendance'),
                        style: const TextStyle(fontSize: 18),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
