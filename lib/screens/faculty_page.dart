import 'package:flutter/material.dart';
import 'take_attendance_page.dart';
import 'attendance_history_page.dart';
import 'faculty_queries_page.dart';
import 'faculty_leave_requests_page.dart';
import 'hod_credit_claims_tab.dart';
import 'hod_placements_tab.dart';

class FacultyPage extends StatelessWidget {
  final Map<String, dynamic> userData;

  const FacultyPage({super.key, required this.userData});

  static const _accent = Color(0xFF059669);
  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF1A1A1A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Faculty Dashboard'),
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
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
                      Icons.school_rounded,
                      size: 64,
                      color: _accent,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    userData['name'] ?? 'Faculty Member',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    userData['email'] ?? '',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildInfoCard(userData),
            const SizedBox(height: 24),
            Text(
              'Quick Actions',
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
              'Take Attendance',
              Icons.how_to_reg_rounded,
              _accent,
              () async {
                final result = await Navigator.push<Map<String, dynamic>>(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        TakeAttendancePage(facultyData: userData),
                  ),
                );
                if (result != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '\u2705 Attendance submitted for ${result['className']} (${result['timeSlot']})',
                      ),
                      backgroundColor: _accent,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Attendance History',
              Icons.history_rounded,
              const Color(0xFF0D9488),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AttendanceHistoryPage(facultyData: userData),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Student Queries',
              Icons.forum_rounded,
              const Color(0xFF2563EB),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        FacultyQueriesPage(facultyData: userData),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildFeatureCard(
              context,
              'Leave Requests',
              Icons.event_note_rounded,
              const Color(0xFF7C3AED),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FacultyLeaveRequestsPage(
                      facultyEmail: userData['email'],
                    ),
                  ),
                );
              },
            ),
            if (userData['email'] == '99230041021@edu.ac.in') ...[
              const SizedBox(height: 12),
              _buildFeatureCard(
                context,
                'Credit Claims Approvals',
                Icons.verified_rounded,
                const Color(0xFFF59E0B),
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => Scaffold(
                        appBar: AppBar(
                          title: const Text('Credit Claims Approvals'),
                          backgroundColor: _bg,
                          foregroundColor: Colors.white,
                        ),
                        backgroundColor: _bg,
                        body: const HODCreditClaimsTab(),
                      ),
                    ),
                  );
                },
              ),
            ],
            if (userData['email'] == '99230041022@edu.ac.in') ...[
              const SizedBox(height: 12),
              _buildFeatureCard(
                context,
                'Placement Hub (Add Jobs)',
                Icons.work_rounded,
                const Color(0xFFEAB308),
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => Scaffold(
                        appBar: AppBar(
                          title: const Text('Placement Hub'),
                          backgroundColor: _bg,
                          foregroundColor: Colors.white,
                        ),
                        backgroundColor: _bg,
                        body: const HODPlacementsTab(),
                      ),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> data) {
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
            'Account Information',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.4),
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Name', data['name'] ?? 'N/A'),
          _buildInfoRow('Email', data['email'] ?? 'N/A'),
          _buildInfoRow(
            'Joined',
            data['createdAt'] != null
                ? DateTime.parse(data['createdAt']).toString().substring(0, 16)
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
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white,
              ),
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
