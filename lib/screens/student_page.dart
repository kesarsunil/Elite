import 'package:flutter/material.dart';
import 'student_attendance_page.dart';
import 'submit_query_page.dart';
import 'apply_leave_page.dart';
import 'student_leave_status_page.dart';
import 'timetable_page.dart';
import 'digital_id_card_page.dart';
import '../services/attendance_service.dart';
import '../services/notification_service.dart';
import '../services/token_service.dart';
import 'dart:async';

class StudentPage extends StatefulWidget {
  final Map<String, dynamic> userData;

  const StudentPage({super.key, required this.userData});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  final AttendanceService _attendanceService = AttendanceService();
  final NotificationService _notificationService = NotificationService();
  final TokenService _tokenService = TokenService();
  StreamSubscription? _notificationListener;

  @override
  void initState() {
    super.initState();
    _checkAndSendNotifications();
    _listenForPendingNotifications();
  }

  @override
  void dispose() {
    _notificationListener?.cancel();
    super.dispose();
  }

  /// Listen for pending notifications in Firestore
  void _listenForPendingNotifications() {
    _notificationListener = _tokenService
        .listenForNotifications(widget.userData['email'])
        .listen((snapshot) async {
          for (var doc in snapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;

            // Show local notification
            await _notificationService.sendNotification(
              title: data['title'] ?? 'Attendance Update',
              body: data['body'] ?? '',
              payload: 'attendance_status',
            );

            // Mark as delivered
            await _tokenService.markNotificationDelivered(doc.id);

            print('📱 Delivered notification: ${data['title']}');
          }
        });
  }

  Future<void> _checkAndSendNotifications() async {
    try {
      final attendanceData = await _attendanceService.getStudentAttendance(
        widget.userData['email'],
      );

      for (var entry in attendanceData.entries) {
        final facultyName = entry.key;
        final data = entry.value;
        final percentage = double.parse(data['percentage'] ?? '0');

        if (percentage < 75) {
          String studentName =
              widget.userData['name'] ?? widget.userData['email'].split('@')[0];

          await _notificationService.sendAttendanceNotification(
            studentName: studentName,
            facultyName: facultyName,
            percentage: percentage,
          );
        }
      }
    } catch (e) {
      print('Error checking attendance for notifications: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          TimetablePage(studentEmail: widget.userData['email']),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.schedule, size: 20),
                      const SizedBox(width: 6),
                      const Text(
                        'Time Table',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade700,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'OFFLINE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.school_outlined,
                      size: 80,
                      color: Colors.orange.shade700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.userData['name'] ?? 'Student',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.userData['email'] ?? '',
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const Text(
              'Welcome to Student Portal',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _buildInfoCard('Account Information', [
              _buildInfoRow('Name', widget.userData['name'] ?? 'N/A'),
              _buildInfoRow('Email', widget.userData['email'] ?? 'N/A'),
              _buildInfoRow(
                'Created At',
                widget.userData['createdAt'] != null
                    ? DateTime.parse(
                        widget.userData['createdAt'],
                      ).toString().substring(0, 16)
                    : 'N/A',
              ),
            ]),
            const SizedBox(height: 20),
            _buildFeatureCard(
              context,
              'My Attendance',
              Icons.calendar_today,
              Colors.green,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentAttendancePage(
                      studentEmail: widget.userData['email'],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _buildFeatureCard(
              context,
              'Attendance Query',
              Icons.question_answer,
              Colors.blue,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        SubmitQueryPage(studentData: widget.userData),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _buildFeatureCard(
              context,
              'Apply Medical Leave',
              Icons.medical_services,
              Colors.red,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ApplyLeavePage(
                      studentEmail: widget.userData['email'],
                      studentName: widget.userData['name'] ?? 'Student',
                      leaveType: 'medical',
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _buildFeatureCard(
              context,
              'Apply On Duty',
              Icons.work,
              Colors.purple,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ApplyLeavePage(
                      studentEmail: widget.userData['email'],
                      studentName: widget.userData['name'] ?? 'Student',
                      leaveType: 'onduty',
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _buildFeatureCard(
              context,
              'Leave Status',
              Icons.assignment,
              Colors.teal,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentLeaveStatusPage(
                      studentEmail: widget.userData['email'],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _buildFeatureCard(
              context,
              'Digital ID Card',
              Icons.badge,
              Colors.indigo,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        DigitalIdCardPage(userData: widget.userData),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.arrow_forward_ios),
            ],
          ),
        ),
      ),
    );
  }
}
