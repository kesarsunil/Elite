import 'package:flutter/material.dart';
import '../services/attendance_service.dart';
import 'student_detailed_attendance_page.dart';

class StudentAttendancePage extends StatefulWidget {
  final String studentEmail;
  const StudentAttendancePage({super.key, required this.studentEmail});

  @override
  State<StudentAttendancePage> createState() => _StudentAttendancePageState();
}

class _StudentAttendancePageState extends State<StudentAttendancePage> {
  final AttendanceService _attendanceService = AttendanceService();
  Map<String, dynamic> _attendanceData = {};
  bool _isLoading = true;

  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF161616);

  static const _subjectColors = [
    Color(0xFF0EA5E9),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
  ];

  Color _colorForIndex(int i) => _subjectColors[i % _subjectColors.length];

  @override
  void initState() {
    super.initState();
    _loadAttendance();
  }

  Future<void> _loadAttendance() async {
    try {
      final data = await _attendanceService.getStudentAttendance(
        widget.studentEmail,
      );
      setState(() {
        _attendanceData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading attendance: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  int get _totalPresent => _attendanceData.values.fold(
    0,
    (sum, d) => sum + ((d['present'] as num?)?.toInt() ?? 0),
  );

  int get _totalClasses => _attendanceData.values.fold(
    0,
    (sum, d) => sum + ((d['total'] as num?)?.toInt() ?? 0),
  );

  int get _totalAbsent => _totalClasses - _totalPresent;

  double get _overallPercentage =>
      _totalClasses == 0 ? 0 : (_totalPresent / _totalClasses) * 100;

  List<double> get _trendData => _attendanceData.values
      .map((d) => double.parse(d['percentage'] ?? '0'))
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('My Attendance'),
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadAttendance();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _attendanceData.isEmpty
          ? _buildEmpty()
          : RefreshIndicator(
              onRefresh: _loadAttendance,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _buildStatRow(),
                  const SizedBox(height: 16),
                  if (_trendData.length >= 2) ...[
                    _buildTrendCard(),
                    const SizedBox(height: 20),
                  ],
                  ..._buildLowAttendanceWarnings(),
                  if (_attendanceData.entries.any(
                    (e) => double.parse(e.value['percentage'] ?? '0') < 75,
                  ))
                    const SizedBox(height: 8),
                  const SizedBox(height: 8),
                  Text(
                    'SUBJECT-WISE ATTENDANCE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: Colors.white.withOpacity(0.35),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(_attendanceData.length, (i) {
                    final entry = _attendanceData.entries.elementAt(i);
                    final data = entry.value;
                    final percentage = double.parse(data['percentage'] ?? '0');
                    return _buildAttendanceCard(
                      entry.key,
                      (data['present'] as num?)?.toInt() ?? 0,
                      (data['total'] as num?)?.toInt() ?? 0,
                      percentage,
                      _colorForIndex(i),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 80,
            color: Colors.white.withOpacity(0.15),
          ),
          const SizedBox(height: 16),
          Text(
            'No attendance records yet',
            style: TextStyle(
              fontSize: 17,
              color: Colors.white.withOpacity(0.35),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your attendance will appear here\nonce faculty takes attendance',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withOpacity(0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow() {
    final overallStr = '${_overallPercentage.toStringAsFixed(0)}%';
    final missStr = '${(100 - _overallPercentage).toStringAsFixed(0)}%';
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            label: 'ATTENDED',
            value: _totalPresent.toString().padLeft(2, '0'),
            icon: Icons.calendar_today_rounded,
            borderColor: const Color(0xFF0EA5E9),
            iconColor: const Color(0xFF0EA5E9),
            badge: '+$overallStr',
            badgeBg: const Color(0xFF064E3B),
            badgeText: const Color(0xFF34D399),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            label: 'MISSED',
            value: _totalAbsent.toString().padLeft(2, '0'),
            icon: Icons.cancel_presentation_rounded,
            borderColor: const Color(0xFFEF4444),
            iconColor: const Color(0xFFEF4444),
            badge: '-$missStr',
            badgeBg: const Color(0xFF450A0A),
            badgeText: const Color(0xFFFCA5A5),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color borderColor,
    required Color iconColor,
    required String badge,
    required Color badgeBg,
    required Color badgeText,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.2,
              color: Colors.white.withOpacity(0.4),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Attendance Trend',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      text: 'Overall performance: ',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.45),
                      ),
                      children: [
                        TextSpan(
                          text: '${_overallPercentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _overallPercentage >= 75
                                ? const Color(0xFF34D399)
                                : const Color(0xFFFCA5A5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ALL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 120,
            child: CustomPaint(
              painter: _TrendPainter(_trendData),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(
              _attendanceData.length,
              (i) => Expanded(
                child: Text(
                  _attendanceData.keys.elementAt(i).split(' ').first,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.white.withOpacity(0.28),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildLowAttendanceWarnings() {
    List<Widget> warnings = [];
    for (var entry in _attendanceData.entries) {
      final facultyName = entry.key;
      final data = entry.value;
      final percentage = double.parse(data['percentage'] ?? '0');
      final int present = (data['present'] as num?)?.toInt() ?? 0;
      final int total = (data['total'] as num?)?.toInt() ?? 0;
      final int classesNeeded = total > 0
          ? ((0.75 * total - present) / 0.25).ceil().clamp(0, 9999)
          : 0;
      if (percentage < 75) {
        warnings.add(
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF450A0A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFEF4444).withOpacity(0.35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.warning_rounded,
                    color: Color(0xFFEF4444),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Low Attendance � $facultyName',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFCA5A5),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${percentage.toStringAsFixed(1)}% � Attend $classesNeeded more ${classesNeeded == 1 ? "class" : "classes"} to reach 75%',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    return warnings;
  }

  Widget _buildAttendanceCard(
    String facultySubject,
    int present,
    int total,
    double percentage,
    Color accent,
  ) {
    final int classesNeeded = percentage < 75 && total > 0
        ? ((0.75 * total - present) / 0.25).ceil().clamp(0, 9999)
        : 0;
    final int absentsAllowed = percentage >= 75 && total > 0
        ? ((present - 0.75 * total) / 0.75).floor().clamp(0, 9999)
        : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => StudentDetailedAttendancePage(
                  studentEmail: widget.studentEmail,
                  facultyName: facultySubject,
                  present: present,
                  total: total,
                  percentage: percentage,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withOpacity(0.2),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(Icons.book_rounded, color: accent, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            facultySubject,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$present / $total classes attended',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withOpacity(0.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: accent.withOpacity(0.5)),
                      ),
                      child: Text(
                        '${percentage.toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: Colors.white.withOpacity(0.07),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      percentage >= 75 ? accent : const Color(0xFFEF4444),
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 12),
                if (percentage < 75)
                  _buildHint(
                    icon: Icons.lightbulb_rounded,
                    bgColor: const Color(0xFF1E3A5F),
                    borderColor: const Color(0xFF2563EB).withOpacity(0.4),
                    iconColor: const Color(0xFF60A5FA),
                    text:
                        'Attend $classesNeeded more ${classesNeeded == 1 ? "class" : "classes"} to reach 75%',
                    textColor: const Color(0xFF93C5FD),
                  )
                else
                  _buildHint(
                    icon: Icons.shield_rounded,
                    bgColor: const Color(0xFF064E3B),
                    borderColor: const Color(0xFF059669).withOpacity(0.4),
                    iconColor: const Color(0xFF34D399),
                    text: absentsAllowed == 0
                        ? 'At the 75% limit � no more absents allowed'
                        : 'Can afford $absentsAllowed more ${absentsAllowed == 1 ? "absent" : "absents"} and stay = 75%',
                    textColor: const Color(0xFF6EE7B7),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Tap for full history',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.22),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 14,
                      color: Colors.white.withOpacity(0.22),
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

  Widget _buildHint({
    required IconData icon,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    required String text,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> data;
  _TrendPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    const cyan = Color(0xFF00D4FF);

    final points = List.generate(data.length, (i) {
      final x = i * size.width / (data.length - 1);
      final y = size.height - (data[i] / 100.0) * size.height;
      return Offset(x, y.clamp(0.0, size.height));
    });

    final linePath = Path()..moveTo(points[0].dx, points[0].dy);
    final fillPath = Path()
      ..moveTo(points[0].dx, size.height)
      ..lineTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final mid = Offset(
        (points[i].dx + points[i + 1].dx) / 2,
        (points[i].dy + points[i + 1].dy) / 2,
      );
      linePath.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
      fillPath.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    linePath.lineTo(points.last.dx, points.last.dy);
    fillPath
      ..lineTo(points.last.dx, points.last.dy)
      ..lineTo(points.last.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [cyan.withOpacity(0.35), cyan.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = cyan
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(linePath, linePaint);

    for (final p in points) {
      canvas.drawCircle(p, 4, Paint()..color = cyan);
      canvas.drawCircle(
        p,
        4,
        Paint()
          ..color = const Color(0xFF161616)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.data != data;
}
