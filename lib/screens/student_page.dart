import 'package:flutter/material.dart';
import 'student_attendance_page.dart';
import 'submit_query_page.dart';
import 'apply_leave_page.dart';
import 'student_leave_status_page.dart';
import 'timetable_page.dart';
// ignore: unused_import
import 'digital_id_card_page.dart';
import 'student_schedule_page.dart';
import 'student_affairs_category_page.dart';
import '../services/attendance_service.dart';
import '../services/notification_service.dart';
import '../services/token_service.dart';
import 'student_jobs_page.dart';
import 'student_credit_claims_page.dart';
import 'package:shake/shake.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  ShakeDetector? _shakeDetector;
  int _shakeCount = 0;
  DateTime? _lastShakeTime;

  static const _accent = Color(0xFFB45309);
  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    _checkAndSendNotifications();
    _listenForPendingNotifications();
    _initShakeDetector();
  }

  void _initShakeDetector() {
    _shakeDetector = ShakeDetector.autoStart(
      onPhoneShake: (event) {
        _handlePhoneShake();
      },
    );
  }

  Future<void> _handlePhoneShake() async {
    final now = DateTime.now();
    if (_lastShakeTime == null || now.difference(_lastShakeTime!).inSeconds > 3) {
      _shakeCount = 1;
    } else {
      _shakeCount++;
    }
    _lastShakeTime = now;

    if (_shakeCount >= 3) {
      _shakeCount = 0; // Reset
      
      // Send SOS to Firebase as a high-priority complaint
      await FirebaseFirestore.instance.collection('student_affairs_complaints').add({
        'studentEmail': widget.userData['email'],
        'studentName': widget.userData['name'] ?? 'Unknown Student',
        'category': 'SOS EMERGENCY',
        'subject': 'SOS Alert triggered by shaking phone!',
        'description': 'Student has triggered an SOS alert. Immediate attention required.',
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'Pending',
      });

      // Notify Student Affairs
      await FirebaseFirestore.instance.collection('pendingNotifications').add({
        'targetRole': 'student_affairs',
        'studentEmail': widget.userData['email'],
        'title': '🚨 SOS EMERGENCY!',
        'body': '${widget.userData['name'] ?? 'A student'} needs immediate help!',
        'status': 'pending',
        'type': 'sos',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🚨 SOS Emergency Alert Sent!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _shakeDetector?.stopListening();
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

            print('Delivered notification: ${data['title']}');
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
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      TimetablePage(studentEmail: widget.userData['email']),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: Colors.white.withOpacity(0.8),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Timetable',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'OFFLINE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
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
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      color: _accent.withOpacity(0.15),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _accent.withOpacity(0.25),
                          blurRadius: 30,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      size: 64,
                      color: _accent,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.userData['name'] ?? 'Student',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.userData['email'] ?? '',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildInfoCard(),
            const SizedBox(height: 24),
            Text(
              'QUICK ACTIONS',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.4),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'My Attendance',
              Icons.calendar_month_rounded,
              const Color(0xFF059669),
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
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Attendance Query',
              Icons.forum_rounded,
              const Color(0xFF2563EB),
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
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Apply Medical Leave',
              Icons.medical_services_rounded,
              const Color(0xFFDC2626),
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
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Apply On Duty',
              Icons.work_rounded,
              const Color(0xFF7C3AED),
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
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Leave Status',
              Icons.assignment_turned_in_rounded,
              const Color(0xFF0D9488),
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
            const SizedBox(height: 12),
            // --- Digital ID Card (Hidden from screen as requested, uncomment to restore) ---
            /*
            _buildFeatureCard(
              context,
              'Digital ID Card',
              Icons.badge_rounded,
              _accent,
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
            const SizedBox(height: 12),
            */
            _buildFeatureCard(
              context,
              'Class Schedule',
              Icons.schedule_rounded,
              const Color(0xFF0EA5E9),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const StudentSchedulePage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Student Affairs Complaint',
              Icons.support_agent_rounded,
              const Color(0xFFD97706),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentAffairsCategoryPage(
                      studentData: widget.userData,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Placement Hub',
              Icons.work_rounded,
              const Color(0xFF10B981),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentJobsPage(
                      studentData: widget.userData,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Credit Claims Request',
              Icons.assignment_turned_in_rounded,
              const Color(0xFFF43F5E),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => StudentCreditClaimsPage(
                      studentData: widget.userData,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACCOUNT INFORMATION',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.4),
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Name', widget.userData['name'] ?? 'N/A'),
          _buildInfoRow('Email', widget.userData['email'] ?? 'N/A'),
          _buildInfoRow(
            'Joined',
            widget.userData['createdAt'] != null
                ? DateTime.parse(
                    widget.userData['createdAt'],
                  ).toString().substring(0, 16)
                : 'N/A',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.white.withOpacity(0.45),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, color: Colors.white),
            ),
          ),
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
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.2),
                      blurRadius: 12,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
