import 'package:flutter/material.dart';
import '../services/schedule_service.dart';

class StudentSchedulePage extends StatefulWidget {
  const StudentSchedulePage({super.key});

  @override
  State<StudentSchedulePage> createState() => _StudentSchedulePageState();
}

class _StudentSchedulePageState extends State<StudentSchedulePage> {
  final ScheduleService _scheduleService = ScheduleService();
  Map<String, List<Map<String, dynamic>>> _grouped = {};
  bool _isLoading = true;
  String? _selectedDay;

  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF161616);

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const _dayColors = {
    'Monday': Color(0xFF0EA5E9),
    'Tuesday': Color(0xFF8B5CF6),
    'Wednesday': Color(0xFF10B981),
    'Thursday': Color(0xFFF59E0B),
    'Friday': Color(0xFFEC4899),
    'Saturday': Color(0xFF14B8A6),
  };

  @override
  void initState() {
    super.initState();
    // Default to today's weekday
    final today = DateTime.now().weekday; // 1=Mon ... 7=Sun
    if (today >= 1 && today <= 6) {
      _selectedDay = _weekdays[today - 1];
    } else {
      _selectedDay = 'Monday';
    }
    _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    try {
      final all = await _scheduleService.getAllSchedules();

      final Map<String, List<Map<String, dynamic>>> grouped = {};
      for (var s in all) {
        final day = s['dayOfWeek'] ?? '';
        grouped.putIfAbsent(day, () => []).add(s);
      }

      // Sort each day's classes by startTime
      for (var list in grouped.values) {
        list.sort(
          (a, b) => (a['startTime'] ?? '').compareTo(b['startTime'] ?? ''),
        );
      }

      setState(() {
        _grouped = grouped;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading schedule: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Class Schedule'),
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadSchedules();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _grouped.isEmpty
          ? _buildEmpty()
          : Column(
              children: [
                _buildDayTabs(),
                Expanded(child: _buildDaySchedule()),
              ],
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_note_rounded,
            size: 80,
            color: Colors.white.withOpacity(0.15),
          ),
          const SizedBox(height: 16),
          Text(
            'No schedules available',
            style: TextStyle(
              fontSize: 17,
              color: Colors.white.withOpacity(0.35),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Class schedules will appear here\nonce the Admin adds them',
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

  Widget _buildDayTabs() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: _weekdays.map((day) {
            final isSelected = _selectedDay == day;
            final hasClasses = _grouped.containsKey(day);
            final color = _dayColors[day] ?? const Color(0xFF0EA5E9);

            return GestureDetector(
              onTap: () => setState(() => _selectedDay = day),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? color.withOpacity(0.2) : _card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? color : Colors.white.withOpacity(0.06),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      day.substring(0, 3).toUpperCase(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? color
                            : Colors.white.withOpacity(0.5),
                      ),
                    ),
                    if (hasClasses) ...[
                      const SizedBox(height: 4),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color
                              : Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDaySchedule() {
    final classes = _grouped[_selectedDay] ?? [];
    final color = _dayColors[_selectedDay] ?? const Color(0xFF0EA5E9);

    if (classes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.weekend_rounded,
              size: 64,
              color: Colors.white.withOpacity(0.12),
            ),
            const SizedBox(height: 12),
            Text(
              'No classes on $_selectedDay',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.3),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSchedules,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: classes.length + 1, // +1 for the summary header
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildDaySummary(classes.length, color);
          }
          final cls = classes[index - 1];
          return _buildClassCard(cls, index - 1, color);
        },
      ),
    );
  }

  Widget _buildDaySummary(int count, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.calendar_today_rounded, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _selectedDay ?? '',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$count ${count == 1 ? "class" : "classes"} scheduled',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClassCard(Map<String, dynamic> cls, int index, Color accent) {
    final className = cls['className'] ?? 'Unknown';
    final timeSlot = cls['timeSlot'] ?? '';
    final facultyName = cls['facultyName'] ?? '';
    final startTime = cls['startTime'] ?? '';
    final endTime = cls['endTime'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: accent.withOpacity(0.4), blurRadius: 8),
                  ],
                ),
              ),
              Container(width: 2, height: 90, color: accent.withOpacity(0.15)),
            ],
          ),
          const SizedBox(width: 14),
          // Card
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.book_rounded,
                          color: accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          className,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 15,
                        color: Colors.white.withOpacity(0.4),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        startTime.isNotEmpty && endTime.isNotEmpty
                            ? '$startTime - $endTime'
                            : timeSlot,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.person_rounded,
                        size: 15,
                        color: Colors.white.withOpacity(0.4),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        facultyName,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
