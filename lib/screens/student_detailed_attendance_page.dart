import 'package:flutter/material.dart';
import '../services/attendance_service.dart';
import 'package:intl/intl.dart';

class StudentDetailedAttendancePage extends StatefulWidget {
  final String studentEmail;
  final String facultyName;
  final int present;
  final int total;
  final double percentage;

  const StudentDetailedAttendancePage({
    super.key,
    required this.studentEmail,
    required this.facultyName,
    required this.present,
    required this.total,
    required this.percentage,
  });

  @override
  State<StudentDetailedAttendancePage> createState() =>
      _StudentDetailedAttendancePageState();
}

class _StudentDetailedAttendancePageState
    extends State<StudentDetailedAttendancePage> {
  final AttendanceService _attendanceService = AttendanceService();
  List<Map<String, dynamic>> _detailedRecords = [];
  bool _isLoading = true;

  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF161616);

  @override
  void initState() {
    super.initState();
    _loadDetailedAttendance();
  }

  Future<void> _loadDetailedAttendance() async {
    try {
      final records = await _attendanceService.getStudentDetailedAttendance(
        widget.studentEmail,
        widget.facultyName,
      );
      records.sort(
        (a, b) => (b['date'] as String).compareTo(a['date'] as String),
      );
      setState(() {
        _detailedRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading details: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color get _accentColor {
    if (widget.percentage >= 75) return const Color(0xFF10B981);
    if (widget.percentage >= 60) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  int get _absent => widget.total - widget.present;

  int get _classesNeeded {
    if (widget.percentage >= 75) return 0;
    return ((0.75 * widget.total - widget.present) / 0.25).ceil().clamp(
      0,
      9999,
    );
  }

  int get _absentsAllowed {
    if (widget.percentage < 75 || widget.total == 0) return 0;
    return ((widget.present - 0.75 * widget.total) / 0.75).floor().clamp(
      0,
      9999,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(widget.facultyName, overflow: TextOverflow.ellipsis),
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadDetailedAttendance();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummaryHeader(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  size: 18,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Attendance History',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_detailedRecords.length} sessions',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.35),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _detailedRecords.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_busy_rounded,
                          size: 60,
                          color: Colors.white.withOpacity(0.15),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No records found',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.35),
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadDetailedAttendance,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      itemCount: _detailedRecords.length,
                      itemBuilder: (context, index) =>
                          _buildRecordTile(_detailedRecords[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader() {
    final accent = _accentColor;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.35), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OVERALL ATTENDANCE',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withOpacity(0.35),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${widget.percentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildMiniStat(
                    'Present',
                    widget.present,
                    const Color(0xFF34D399),
                  ),
                  const SizedBox(height: 10),
                  _buildMiniStat('Absent', _absent, const Color(0xFFFCA5A5)),
                  const SizedBox(height: 10),
                  _buildMiniStat('Total', widget.total, Colors.white),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: widget.percentage / 100,
              backgroundColor: Colors.white.withOpacity(0.07),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: widget.percentage < 75
                  ? const Color(0xFF1E3A5F)
                  : const Color(0xFF064E3B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: widget.percentage < 75
                    ? const Color(0xFF2563EB).withOpacity(0.5)
                    : const Color(0xFF059669).withOpacity(0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.percentage < 75
                      ? Icons.lightbulb_rounded
                      : Icons.shield_rounded,
                  color: widget.percentage < 75
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF34D399),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.percentage < 75
                        ? 'Attend $_classesNeeded more ${_classesNeeded == 1 ? "class" : "classes"} to reach 75%'
                        : _absentsAllowed == 0
                        ? 'At the 75% limit � no more absents allowed'
                        : 'Can afford $_absentsAllowed more ${_absentsAllowed == 1 ? "absent" : "absents"} and stay = 75%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.percentage < 75
                          ? const Color(0xFF93C5FD)
                          : const Color(0xFF6EE7B7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, int value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withOpacity(0.38),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildRecordTile(Map<String, dynamic> record) {
    final isPresent = record['present'] as bool;
    final date = DateTime.tryParse(record['date'] ?? '') ?? DateTime.now();
    final timeSlot = record['timeSlot'] as String? ?? '';
    final statusColor = isPresent
        ? const Color(0xFF34D399)
        : const Color(0xFFEF4444);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPresent
              ? const Color(0xFF34D399).withOpacity(0.15)
              : const Color(0xFFEF4444).withOpacity(0.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isPresent ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: statusColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, MMM d, yyyy').format(date),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 13,
                      color: Colors.white.withOpacity(0.35),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      timeSlot,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.45),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: statusColor.withOpacity(0.4)),
            ),
            child: Text(
              isPresent ? 'Present' : 'Absent',
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
