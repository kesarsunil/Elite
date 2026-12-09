import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shake/shake.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/sis_service.dart';
import '../services/attendance_service.dart';
import '../services/notification_service.dart';
import '../services/token_service.dart';
import '../services/location_service.dart';
import 'student_attendance_page.dart';
import 'student_detailed_attendance_page.dart';
import 'submit_query_page.dart';
import 'apply_leave_page.dart';
import 'student_leave_status_page.dart';
import 'timetable_page.dart';
import 'student_schedule_page.dart';
import 'student_affairs_category_page.dart';
import 'student_jobs_page.dart';
import 'student_credit_claims_page.dart';

class StudentPage extends StatefulWidget {
  final Map<String, dynamic> userData;
  final List<SisAttendance>? initialAttendance;

  const StudentPage({
    super.key,
    required this.userData,
    this.initialAttendance,
  });

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  final SisService _sisService = SisService();
  final AttendanceService _attendanceService = AttendanceService();
  final NotificationService _notificationService = NotificationService();
  final TokenService _tokenService = TokenService();

  List<SisAttendance> _attendance = [];
  bool _isLoadingAttendance = false;
  String? _attendanceError;

  Map<String, dynamic> _facultyAttendance = {};
  bool _isLoadingFacultyAttendance = false;

  int _selectedTabIndex = 0; // 0: Attendance, 1: College Services
  int _attendanceSourceMode = 0; // 0: SIS Portal, 1: Faculty Records

  StreamSubscription? _notificationListener;
  ShakeDetector? _shakeDetector;
  int _shakeCount = 0;
  DateTime? _lastShakeTime;
  Timer? _sisPollingTimer;
  StreamSubscription? _livePositionSubscription;
  StreamSubscription<DocumentSnapshot>? _activeSosDocSubscription;
  String? _activeSosDocId;

  static const _bg = Color(0xFF09090B);
  static const _card = Color(0xFF18181B);
  static const _border = Color(0xFF27272A);
  static const _accent = Color(0xFFB45309);
  static const _green = Color(0xFF10B981);
  static const _red = Color(0xFFEF4444);
  static const _muted = Color(0xFFA1A1AA);

  @override
  void initState() {
    super.initState();

    final isSisUser = widget.userData['authSource'] == 'sis';
    if (widget.initialAttendance != null && widget.initialAttendance!.isNotEmpty) {
      _attendance = widget.initialAttendance!;
      _attendanceSourceMode = 0;
      _triggerSisUpdateCheck();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAttendanceNotifications();
      });
    } else if (isSisUser) {
      _attendanceSourceMode = 0;
      _loadSisAttendance();
    } else {
      // HOD-registered student
      _attendanceSourceMode = 1;
      _loadFacultyAttendance();
      _loadSisAttendance(silent: true);
    }

    _loadFacultyAttendance();
    _listenForPendingNotifications();
    _initShakeDetector();
    _startSisBackgroundPolling();
  }

  void _triggerSisUpdateCheck() {
    final regNo = widget.userData['registerNo']?.toString() ??
        widget.userData['registerNumber']?.toString() ??
        widget.userData['email']?.toString().split('@').first ??
        '';
    final studentName = widget.userData['name']?.toString() ??
        widget.userData['email']?.toString().split('@').first ??
        'Student';

    if (regNo.isNotEmpty && _attendance.isNotEmpty) {
      _sisService.checkAndNotifySisUpdates(
        registerNo: regNo,
        studentName: studentName,
        newAttendance: _attendance,
      );
    }
  }

  void _startSisBackgroundPolling() {
    _sisPollingTimer?.cancel();
    _sisPollingTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      if (!mounted) return;
      await _loadSisAttendance(silent: true);
    });
  }

  Future<void> _loadSisAttendance({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoadingAttendance = true;
        _attendanceError = null;
      });
    }

    final result = await _sisService.getAttendance();

    if (!mounted) return;

    if (result.isSuccess && result.data != null) {
      setState(() {
        _attendance = result.data!;
        _isLoadingAttendance = false;
        _attendanceError = null;
      });
      _checkAttendanceNotifications();
      _triggerSisUpdateCheck();
    } else {
      final cached = await _sisService.getCachedAttendance();
      setState(() {
        if (cached.isNotEmpty) {
          _attendance = cached;
        }
        _isLoadingAttendance = false;
        _attendanceError = cached.isNotEmpty
            ? null
            : (result.errorMessage ?? 'Unable to fetch SIS attendance');
      });
      if (cached.isNotEmpty) {
        _checkAttendanceNotifications();
        _triggerSisUpdateCheck();
      }
    }
  }

  Future<void> _loadFacultyAttendance() async {
    final email = widget.userData['email']?.toString() ?? '';
    if (email.isEmpty) return;

    setState(() {
      _isLoadingFacultyAttendance = true;
    });

    try {
      final data = await _attendanceService.getStudentAttendance(email);
      if (mounted) {
        setState(() {
          _facultyAttendance = data;
          _isLoadingFacultyAttendance = false;
        });
        _checkFacultyAttendanceNotifications();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingFacultyAttendance = false;
        });
      }
    }
  }

  void _checkAttendanceNotifications() {
    final studentName = widget.userData['name']?.toString() ??
        widget.userData['email']?.toString().split('@').first ??
        'Student';

    for (final subject in _attendance) {
      if (subject.percentage < 75.0 && subject.total > 0) {
        _notificationService.sendLowAttendanceWarningNotification(
          studentName: studentName,
          courseName: subject.courseName,
          courseCode: subject.courseCode,
          percentage: subject.percentage,
          neededClasses: subject.neededClasses,
          notificationId: subject.courseCode.hashCode.abs() % 100000,
        );
      }
    }
  }

  void _checkFacultyAttendanceNotifications() {
    final studentName = widget.userData['name']?.toString() ??
        widget.userData['email']?.toString().split('@').first ??
        'Student';

    _facultyAttendance.forEach((facultyName, data) {
      if (data is Map<String, dynamic>) {
        final present = (data['present'] as num?)?.toInt() ?? 0;
        final total = (data['total'] as num?)?.toInt() ?? 0;
        if (total > 0) {
          final pct = (present / total) * 100.0;
          if (pct < 75.0) {
            final needed =
                ((0.75 * total - present) / 0.25).ceil().clamp(0, 9999);
            _notificationService.sendLowAttendanceWarningNotification(
              studentName: studentName,
              courseName: facultyName,
              courseCode: facultyName,
              percentage: pct,
              neededClasses: needed,
              notificationId: facultyName.hashCode.abs() % 100000,
            );
          }
        }
      }
    });
  }

  void _initShakeDetector() {
    try {
      _shakeDetector = ShakeDetector.autoStart(
        onPhoneShake: (event) {
          _handlePhoneShake();
        },
      );
    } catch (_) {}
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
      _shakeCount = 0;
      await _triggerSosEmergency();
    }
  }

  void _stopLiveSosTracking() {
    _livePositionSubscription?.cancel();
    _livePositionSubscription = null;
    _activeSosDocSubscription?.cancel();
    _activeSosDocSubscription = null;
    _activeSosDocId = null;
  }

  Future<void> _triggerSosEmergency() async {
    try {
      // 1. Fetch live GPS location immediately
      final location = await LocationService().getCurrentLocation();

      final lat = location?.latitude;
      final lng = location?.longitude;
      final mapsUrl = location?.mapsUrl ??
          (lat != null && lng != null
              ? 'https://www.google.com/maps/search/?api=1&query=$lat,$lng'
              : null);

      final locDesc = location?.addressDescription ??
          (lat != null && lng != null
              ? 'GPS: ${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}'
              : 'GPS pending');

      // 2. Direct automatic Firestore entry with liveTrackingActive: true
      final docRef = await FirebaseFirestore.instance
          .collection('student_affairs_complaints')
          .add({
        'studentEmail': widget.userData['email'],
        'studentName': widget.userData['name'] ?? 'Unknown Student',
        'category': 'SOS EMERGENCY',
        'subject': '🚨 Phone Shake SOS with Live Location!',
        'description':
            'Student triggered an urgent SOS Emergency by shaking phone. Live GPS tracking active.',
        'latitude': lat,
        'longitude': lng,
        'mapsUrl': mapsUrl,
        'locationAccuracy': location?.accuracy,
        'locationSource': location?.source,
        'locationDescription': locDesc,
        'liveTrackingActive': true,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'Pending',
      });

      // 3. Immediately queue high-priority notification to Security and Student Affairs
      await FirebaseFirestore.instance.collection('pendingNotifications').add({
        'targetRole': 'student_affairs',
        'studentEmail': widget.userData['email'],
        'title': '🚨 SOS EMERGENCY ALERT!',
        'body':
            '${widget.userData['name'] ?? 'A student'} needs immediate help!\nLocation: $locDesc',
        'latitude': lat,
        'longitude': lng,
        'mapsUrl': mapsUrl,
        'status': 'pending',
        'type': 'sos',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Automatically stream live position updates to Security until resolved
      _activeSosDocId = docRef.id;

      // Listen to the document in Firestore: stop automatically when status is 'Resolved' or liveTrackingActive == false
      _activeSosDocSubscription?.cancel();
      _activeSosDocSubscription = docRef.snapshots().listen((snapshot) {
        if (!snapshot.exists) return;
        final data = snapshot.data();
        if (data == null) return;
        final status = (data['status'] ?? '').toString().toLowerCase();
        final liveActive = data['liveTrackingActive'] as bool? ?? true;

        if (status == 'resolved' || !liveActive) {
          _stopLiveSosTracking();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  '✅ Security/Student Affairs resolved your SOS! Live location sharing stopped.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                backgroundColor: Color(0xFF059669),
                behavior: SnackBarBehavior.floating,
                duration: Duration(seconds: 4),
              ),
            );
          }
        }
      });

      // Stream ongoing location updates
      _livePositionSubscription?.cancel();
      _livePositionSubscription = LocationService().startLiveTracking(
        onLocationUpdate: (pos) async {
          if (_activeSosDocId == null) return;
          try {
            await FirebaseFirestore.instance
                .collection('student_affairs_complaints')
                .doc(_activeSosDocId)
                .update({
              'latitude': pos.latitude,
              'longitude': pos.longitude,
              'mapsUrl':
                  'https://www.google.com/maps/search/?api=1&query=${pos.latitude},${pos.longitude}',
              'locationAccuracy': pos.accuracy,
              'lastLocationUpdate': FieldValue.serverTimestamp(),
            });
          } catch (_) {}
        },
      );

      // 5. Automatic floating notification without any blocking popup or "OK" button
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.emergency_share_rounded,
                    color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '🚨 SOS Triggered! Live GPS location shared with Security & Student Affairs automatically.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFDC2626),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending SOS: $e');
      }
    }
  }

  void _listenForPendingNotifications() {
    try {
      final email = widget.userData['email']?.toString() ?? '';
      if (email.isEmpty) return;

      _notificationListener =
          _tokenService.listenForNotifications(email).listen((QuerySnapshot snapshot) async {
        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          await _notificationService.sendNotification(
            title: data['title'] ?? 'Attendance Update',
            body: data['body'] ?? '',
            payload: 'attendance_status',
          );
          await _tokenService.markNotificationDelivered(doc.id);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _stopLiveSosTracking();
    _sisPollingTimer?.cancel();
    _shakeDetector?.stopListening();
    _notificationListener?.cancel();
    super.dispose();
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log Out', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to log out of your session?',
          style: TextStyle(color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: _muted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await _sisService.clearSavedCredentials();
              _sisService.clearSession();
              if (mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
            child: const Text('Log Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  double get _overallPercentage {
    if (_attendance.isEmpty) return 0.0;
    final totalClasses = _attendance.fold<int>(0, (sum, s) => sum + s.total);
    final totalPresent = _attendance.fold<int>(
      0,
      (sum, s) => sum + s.effectivePresent,
    );
    if (totalClasses == 0) return 0.0;
    return (totalPresent / totalClasses) * 100.0;
  }

  int get _belowThresholdCount =>
      _attendance.where((s) => s.percentage < 75.0).length;

  int get _facultyTotalPresent => _facultyAttendance.values.fold(
        0,
        (sum, d) => sum + ((d['present'] as num?)?.toInt() ?? 0),
      );

  int get _facultyTotalClasses => _facultyAttendance.values.fold(
        0,
        (sum, d) => sum + ((d['total'] as num?)?.toInt() ?? 0),
      );

  double get _facultyOverallPercentage => _facultyTotalClasses == 0
      ? 0.0
      : (_facultyTotalPresent / _facultyTotalClasses) * 100.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedTabIndex == 0 ? 'Student Attendance' : 'College Services',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            if (_selectedTabIndex == 0 && _attendanceSourceMode == 0 && _attendance.isNotEmpty)
              Text(
                'SIS Portal · ${_attendance.length} subjects',
                style: const TextStyle(fontSize: 12, color: _muted),
              )
            else if (_selectedTabIndex == 0 && _attendanceSourceMode == 1)
              Text(
                'Faculty Records · ${_facultyAttendance.length} faculties',
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
          ],
        ),
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Timetable quick access button
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TimetablePage(
                    studentEmail: widget.userData['email'] ?? '',
                  ),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule_rounded, size: 14, color: _muted),
                  SizedBox(width: 4),
                  Text(
                    'Timetable',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh Attendance',
            icon: (_isLoadingAttendance || _isLoadingFacultyAttendance)
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: () {
              if (_attendanceSourceMode == 0) {
                _loadSisAttendance();
              } else {
                _loadFacultyAttendance();
              }
            },
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      body: _selectedTabIndex == 0
          ? _buildAttendanceTab()
          : _buildServicesTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTabIndex,
        backgroundColor: _card,
        selectedItemColor: _accent,
        unselectedItemColor: _muted,
        elevation: 8,
        onTap: (index) {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.assessment_rounded),
            label: 'Attendance',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Services',
          ),
        ],
      ),
    );
  }

  // --- TAB 1: ATTENDANCE (Supports both SIS Portal and Faculty Records) ---

  Widget _buildAttendanceTab() {
    return Column(
      children: [
        // Top Source Toggle: [ SIS Portal ]  [ Faculty Records ]
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _attendanceSourceMode = 0);
                      if (_attendance.isEmpty) {
                        _loadSisAttendance();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _attendanceSourceMode == 0 ? _accent : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.school_rounded,
                            size: 16,
                            color: _attendanceSourceMode == 0 ? Colors.white : _muted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'SIS Portal',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _attendanceSourceMode == 0 ? Colors.white : _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _attendanceSourceMode = 1);
                      if (_facultyAttendance.isEmpty) {
                        _loadFacultyAttendance();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _attendanceSourceMode == 1 ? const Color(0xFF059669) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.how_to_reg_rounded,
                            size: 16,
                            color: _attendanceSourceMode == 1 ? Colors.white : _muted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Faculty Records',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _attendanceSourceMode == 1 ? Colors.white : _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        Expanded(
          child: _attendanceSourceMode == 0
              ? _buildSisAttendanceView()
              : _buildFacultyAttendanceView(),
        ),
      ],
    );
  }

  // --- SIS ATTENDANCE VIEW (Proxima-style) ---

  Widget _buildSisAttendanceView() {
    if (_isLoadingAttendance && _attendance.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: _accent),
            const SizedBox(height: 16),
            Text(
              'Fetching attendance from SIS...',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ],
        ),
      );
    }

    if (_attendanceError != null && _attendance.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sync_problem_rounded, color: _accent, size: 48),
              ),
              const SizedBox(height: 16),
              const Text(
                'SIS Portal Not Connected',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your SIS register number and password to fetch live portal attendance.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _border),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _loadSisAttendance,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: _accent),
                    onPressed: _showConnectSisDialog,
                    icon: const Icon(Icons.login_rounded, size: 18, color: Colors.white),
                    label: const Text('Connect SIS', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (_attendance.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy_rounded, size: 64, color: _muted.withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            const Text(
              'No attendance records found in SIS',
              style: TextStyle(color: _muted, fontSize: 15),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: _accent),
              onPressed: _loadSisAttendance,
              icon: const Icon(Icons.refresh, size: 18, color: Colors.white),
              label: const Text('Refresh', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    final overall = _overallPercentage;
    final belowCount = _belowThresholdCount;

    return RefreshIndicator(
      onRefresh: _loadSisAttendance,
      color: _accent,
      backgroundColor: _card,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Proxima-style Summary Card
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSummaryColumn(
                  label: 'Overall',
                  value: '${overall.toStringAsFixed(1)}%',
                  color: overall >= 75.0 ? _green : _red,
                ),
                Container(width: 1, height: 40, color: _border),
                _buildSummaryColumn(
                  label: 'Subjects',
                  value: '${_attendance.length}',
                  color: Colors.white,
                ),
                Container(width: 1, height: 40, color: _border),
                _buildSummaryColumn(
                  label: 'Below 75%',
                  value: '$belowCount',
                  color: belowCount > 0 ? _red : _green,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Low attendance alert banner if any
          if (belowCount > 0) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _red.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: _red, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$belowCount subject${belowCount == 1 ? "" : "s"} below 75% threshold!',
                          style: const TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'You have less than 75% in one or more subjects. Go to those classes!',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      _checkAttendanceNotifications();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('⚠️ Low attendance alert notifications sent to your tray!'),
                          backgroundColor: _red,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _red.withValues(alpha: 0.6)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.notifications_active, color: _red, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'Alert Me',
                            style: TextStyle(
                              color: Color(0xFFFCA5A5),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // SIS Attendance Live Update Banner & Notification Tester
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _accent.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.notifications_active_rounded, color: _accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SIS Attendance Alerts Active',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Notifies this login with Present/Absent, class time & sir name whenever SIS updates.',
                        style: TextStyle(
                          color: _muted.withValues(alpha: 0.85),
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _sendTestAttendanceNotification,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _accent.withValues(alpha: 0.5)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_arrow_rounded, color: _accent, size: 14),
                        SizedBox(width: 2),
                        Text(
                          'Test',
                          style: TextStyle(
                            color: _accent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'REGISTERED SUBJECTS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: _muted.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 10),

          // Subject Attendance Cards (Matching Proxima SisAttendanceCard)
          ..._attendance.map((subject) => _buildProximaSubjectCard(subject)),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- FACULTY ATTENDANCE VIEW (Firestore Faculty-marked records) ---

  Widget _buildFacultyAttendanceView() {
    if (_isLoadingFacultyAttendance && _facultyAttendance.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF059669)));
    }

    if (_facultyAttendance.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_note_rounded, size: 64, color: _muted.withValues(alpha: 0.4)),
              const SizedBox(height: 16),
              const Text(
                'No Faculty Records Found',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Records will appear once faculty members mark attendance in class for ${widget.userData['email']}.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                onPressed: _loadFacultyAttendance,
                icon: const Icon(Icons.refresh, size: 18, color: Colors.white),
                label: const Text('Refresh', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final overall = _facultyOverallPercentage;
    final totalPresent = _facultyTotalPresent;
    final totalClasses = _facultyTotalClasses;
    final totalAbsent = totalClasses - totalPresent;

    return RefreshIndicator(
      onRefresh: _loadFacultyAttendance,
      color: const Color(0xFF059669),
      backgroundColor: _card,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Stat Cards (Attended / Missed)
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF0EA5E9), width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, color: Color(0xFF0EA5E9), size: 20),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF064E3B),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${overall.toStringAsFixed(0)}%',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF34D399),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'ATTENDED',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          color: Colors.white.withValues(alpha: 0.4),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        totalPresent.toString().padLeft(2, '0'),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _red, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.cancel_presentation_rounded, color: _red, size: 20),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF450A0A),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '-${(100 - overall).toStringAsFixed(0)}%',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFFCA5A5),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'MISSED',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          color: Colors.white.withValues(alpha: 0.4),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        totalAbsent.toString().padLeft(2, '0'),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Text(
            'FACULTY-WISE SESSIONS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: _muted.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 10),

          ..._facultyAttendance.entries.map((entry) {
            final facultyName = entry.key;
            final data = entry.value as Map<String, dynamic>;
            final present = (data['present'] as num?)?.toInt() ?? 0;
            final total = (data['total'] as num?)?.toInt() ?? 0;
            final percentage = double.tryParse(data['percentage']?.toString() ?? '0') ?? 0.0;
            final isBelow = percentage < 75.0;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isBelow ? _red.withValues(alpha: 0.3) : _border,
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (isBelow ? _red : const Color(0xFF059669)).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.school_rounded,
                    color: isBelow ? _red : const Color(0xFF059669),
                    size: 22,
                  ),
                ),
                title: Text(
                  facultyName,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                ),
                subtitle: Text(
                  '$present / $total classes attended',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isBelow ? _red : _green).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (isBelow ? _red : _green).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        '${percentage.toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: isBelow ? _red : _green,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right_rounded, color: _muted),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StudentDetailedAttendancePage(
                        studentEmail: widget.userData['email'] ?? '',
                        facultyName: facultyName,
                        present: present,
                        total: total,
                        percentage: percentage,
                      ),
                    ),
                  );
                },
              ),
            );
          }),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _sendTestAttendanceNotification() async {
    final studentName = widget.userData['name']?.toString() ??
        widget.userData['email']?.toString().split('@').first ??
        'Student';
    final sampleCourse = _attendance.isNotEmpty ? _attendance.first : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.notifications_active_rounded, color: _accent, size: 22),
                SizedBox(width: 8),
                Text(
                  'Test SIS Attendance Alert',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Verify how notifications appear on this device when SIS updates attendance with your Present/Absent status, class time slot, and faculty name:',
              style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                    label: const Text(
                      'Test Present',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _sisService.sendTestSisNotification(
                        studentName: studentName,
                        courseName: sampleCourse?.courseName ?? 'Cloud Computing',
                        courseCode: sampleCourse?.courseCode ?? '21CSE301',
                        status: 'Present',
                        timeSlot: '10:00 AM - 11:00 AM',
                        facultyName: 'Dr. S. Ramesh, AP/CSE',
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Row(
                              children: [
                                Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text('✅ Present notification sent! Check your notification bar.'),
                                ),
                              ],
                            ),
                            backgroundColor: _green,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.cancel_rounded, size: 18),
                    label: const Text(
                      'Test Absent',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _sisService.sendTestSisNotification(
                        studentName: studentName,
                        courseName: sampleCourse?.courseName ?? 'Cloud Computing',
                        courseCode: sampleCourse?.courseCode ?? '21CSE301',
                        status: 'Absent',
                        timeSlot: '11:15 AM - 12:15 PM',
                        facultyName: 'Dr. S. Ramesh, AP/CSE',
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Row(
                              children: [
                                Icon(Icons.cancel_rounded, color: Colors.white, size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text('❌ Absent notification sent! Check your notification bar.'),
                                ),
                              ],
                            ),
                            backgroundColor: _red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.warning_amber_rounded, size: 18),
                label: const Text(
                  'Test Low Attendance Alert (< 75% "Go to class")',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  SisAttendance? belowCourse;
                  for (final c in _attendance) {
                    if (c.percentage < 75.0) {
                      belowCourse = c;
                      break;
                    }
                  }
                  await _sisService.sendTestLowAttendanceNotification(
                    studentName: studentName,
                    courseName: belowCourse?.courseName ?? 'Data Structures & Algorithms',
                    courseCode: belowCourse?.courseCode ?? '21CSE202',
                    percentage: belowCourse?.percentage ?? 68.5,
                    neededClasses: belowCourse?.neededClasses ?? 3,
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text('⚠️ "< 75% Go to class" alert sent! Check your notification bar.'),
                            ),
                          ],
                        ),
                        backgroundColor: Color(0xFFD97706),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryColumn({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ],
    );
  }

  Widget _buildProximaSubjectCard(SisAttendance subject) {
    final isBelow = subject.percentage < 75.0;
    final percentColor = isBelow ? _red : _green;
    final needed = subject.neededClasses;
    final canMiss = subject.canMissClasses;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isBelow ? _red.withValues(alpha: 0.04) : _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isBelow ? _red.withValues(alpha: 0.35) : _border,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openSubjectHistorySheet(subject),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Course Name & Percentage Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subject.courseName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${subject.courseCode} · ${subject.credits} credits',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${subject.percentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: percentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Linear Progress Indicator
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (subject.percentage / 100.0).clamp(0.0, 1.0),
                    backgroundColor: _border,
                    valueColor: AlwaysStoppedAnimation<Color>(percentColor),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 12),

                // Attendance Stats Row
                Row(
                  children: [
                    _buildStatPill('Present', '${subject.present}', _green),
                    const SizedBox(width: 8),
                    _buildStatPill('Absent', '${subject.absent}', _red),
                    const SizedBox(width: 8),
                    _buildStatPill('Total', '${subject.total}', _muted),
                    if (subject.onDuty > 0) ...[
                      const SizedBox(width: 8),
                      _buildStatPill('OD', '${subject.onDuty}', const Color(0xFF8B5CF6)),
                    ],
                    if (subject.medicalLeave > 0) ...[
                      const SizedBox(width: 8),
                      _buildStatPill('ML', '${subject.medicalLeave}', const Color(0xFFF59E0B)),
                    ],
                  ],
                ),

                // Need / Can Miss classes alert (Proxima style)
                const SizedBox(height: 10),
                if (isBelow)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _red.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      '⚠ Need $needed more class${needed == 1 ? "" : "es"} to reach 75%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _red,
                      ),
                    ),
                  )
                else if (canMiss > 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _green.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      '✓ Can miss $canMiss more class${canMiss == 1 ? "" : "es"}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _green,
                      ),
                    ),
                  ),

                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Tap to view date history',
                      style: TextStyle(
                        fontSize: 10,
                        color: _muted.withValues(alpha: 0.4),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 14,
                      color: _muted.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatPill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color.withValues(alpha: 0.8),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // --- Connect SIS Dialog for HOD students who want to link SIS ---
  void _showConnectSisDialog() {
    final regNoController = TextEditingController();
    final pwdController = TextEditingController();
    bool obscure = true;
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            backgroundColor: _card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Connect SIS Portal', style: TextStyle(color: Colors.white)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Enter your Kalasalingam SIS credentials to fetch live attendance records.',
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: regNoController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Register Number',
                      hintText: 'e.g. 9921004xxxx',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pwdController,
                    obscureText: obscure,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setDlgState(() => obscure = !obscure),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel', style: TextStyle(color: _muted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _accent),
                onPressed: loading
                    ? null
                    : () async {
                        final reg = regNoController.text.trim();
                        final pwd = pwdController.text;
                        if (reg.isEmpty || pwd.isEmpty) return;

                        setDlgState(() => loading = true);
                        final res = await _sisService.loginAndFetch(reg, pwd);
                        setDlgState(() => loading = false);

                        if (res.isSuccess && res.data != null) {
                          Navigator.pop(ctx);
                          setState(() {
                            _attendance = res.data!;
                            _attendanceError = null;
                            _attendanceSourceMode = 0;
                          });
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(res.errorMessage ?? 'SIS Login failed'),
                              backgroundColor: _red,
                            ),
                          );
                        }
                      },
                child: loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Connect', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- Subject History Bottom Sheet ---
  void _openSubjectHistorySheet(SisAttendance subject) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return _SubjectHistorySheetContent(
          subject: subject,
          sisService: _sisService,
        );
      },
    );
  }

  // --- TAB 2: COLLEGE SERVICES (Original FAT Features) ---

  Widget _buildServicesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile header
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withValues(alpha: 0.25),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 50,
                    color: _accent,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.userData['name'] ?? 'Student',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.userData['email'] ?? '',
                  style: const TextStyle(fontSize: 13, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          _buildInfoCard(),
          const SizedBox(height: 24),

          Text(
            'QUICK ACTIONS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _muted.withValues(alpha: 0.6),
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),

          _buildFeatureCard(
            'My Attendance (Faculty Records)',
            Icons.calendar_month_rounded,
            const Color(0xFF059669),
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => StudentAttendancePage(
                    studentEmail: widget.userData['email'] ?? '',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          _buildFeatureCard(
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
            'Apply Medical Leave',
            Icons.medical_services_rounded,
            const Color(0xFFDC2626),
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ApplyLeavePage(
                    studentEmail: widget.userData['email'] ?? '',
                    studentName: widget.userData['name'] ?? 'Student',
                    leaveType: 'medical',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          _buildFeatureCard(
            'Apply On Duty',
            Icons.work_rounded,
            const Color(0xFF7C3AED),
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ApplyLeavePage(
                    studentEmail: widget.userData['email'] ?? '',
                    studentName: widget.userData['name'] ?? 'Student',
                    leaveType: 'onduty',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          _buildFeatureCard(
            'Leave Status',
            Icons.assignment_turned_in_rounded,
            const Color(0xFF0D9488),
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => StudentLeaveStatusPage(
                    studentEmail: widget.userData['email'] ?? '',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          _buildFeatureCard(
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
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACCOUNT INFORMATION',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _muted.withValues(alpha: 0.6),
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          _buildInfoRow('Name', widget.userData['name'] ?? 'N/A'),
          if (widget.userData['registerNo'] != null)
            _buildInfoRow('Register No', widget.userData['registerNo'].toString()),
          _buildInfoRow('Email', widget.userData['email'] ?? 'N/A'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: _muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Subject History Bottom Sheet Content ---

class _SubjectHistorySheetContent extends StatefulWidget {
  final SisAttendance subject;
  final SisService sisService;

  const _SubjectHistorySheetContent({
    required this.subject,
    required this.sisService,
  });

  @override
  State<_SubjectHistorySheetContent> createState() =>
      _SubjectHistorySheetContentState();
}

class _SubjectHistorySheetContentState
    extends State<_SubjectHistorySheetContent> {
  bool _loading = true;
  String? _error;
  List<SisAttendanceHistory> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final res = await widget.sisService
        .getSubjectAttendanceHistory(widget.subject.detailsUrl);

    if (!mounted) return;

    if (res.isSuccess && res.data != null) {
      setState(() {
        _history = res.data!;
        _loading = false;
      });
    } else {
      setState(() {
        _error = res.errorMessage ?? 'Unable to load attendance history';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.subject.courseName,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.subject.courseCode} · ${widget.subject.percentage.toStringAsFixed(1)}% Attendance',
            style: const TextStyle(fontSize: 13, color: Color(0xFFA1A1AA)),
          ),
          const Divider(color: Color(0xFF27272A), height: 24),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFB45309)),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _error!,
                              style: const TextStyle(color: Color(0xFFEF4444)),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB45309),
                              ),
                              onPressed: _loadHistory,
                              child: const Text('Retry',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      )
                    : _history.isEmpty
                        ? const Center(
                            child: Text(
                              'No detailed date records found.',
                              style: TextStyle(color: Color(0xFFA1A1AA)),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _history.length,
                            separatorBuilder: (_, __) =>
                                const Divider(color: Color(0xFF27272A), height: 1),
                            itemBuilder: (ctx, i) {
                              final item = _history[i];
                              final isPresent = item.status == 'Present';
                              final isAbsent = item.status == 'Absent';
                              final color = isPresent
                                  ? const Color(0xFF10B981)
                                  : isAbsent
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFFF59E0B);

                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isPresent
                                            ? Icons.check
                                            : isAbsent
                                                ? Icons.close
                                                : Icons.schedule,
                                        color: color,
                                        size: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.date,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                          if (item.slotName != null &&
                                              item.slotName!.isNotEmpty)
                                            Text(
                                              item.slotName!,
                                              style: const TextStyle(
                                                color: Color(0xFFA1A1AA),
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        item.status,
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
