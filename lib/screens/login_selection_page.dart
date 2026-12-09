import 'dart:async';
import 'package:flutter/material.dart';
import 'hod_login_page.dart';
import 'faculty_login_page.dart';
import 'student_login_page.dart';
import 'student_affairs_login_page.dart';
import 'timetable_page.dart';
import 'security_login_page.dart';

class LoginSelectionPage extends StatefulWidget {
  const LoginSelectionPage({super.key});

  @override
  State<LoginSelectionPage> createState() => _LoginSelectionPageState();
}

class _LoginSelectionPageState extends State<LoginSelectionPage> {
  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF1A1A1A);

  final _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      // Using 2 slides while Digital ID Card is hidden (change back to 3 to restore)
      final next = (_currentPage + 1) % 4;
      if (!_pageController.hasClients) return;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 48),
                    // Logo
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F0E8),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.08),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'CMS',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown.shade700,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'College Management\nSystem',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Select Your Role',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.45),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 52),
                    _buildRoleCard(
                      context,
                      'Admin Portal',
                      Icons.domain,
                      const Color(0xFF7C3AED),
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const HODLoginPage()),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRoleCard(
                      context,
                      'Faculty',
                      Icons.school,
                      const Color(0xFF059669),
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FacultyLoginPage(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRoleCard(
                      context,
                      'Student',
                      Icons.person_outline,
                      const Color(0xFFB45309),
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StudentLoginPage(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRoleCard(
                      context,
                      'Student Affairs',
                      Icons.admin_panel_settings_rounded,
                      const Color(0xFFD97706),
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StudentAffairsLoginPage(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRoleCard(
                      context,
                      'Securities',
                      Icons.security_rounded,
                      const Color(0xFF0284C7),
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SecurityLoginPage(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Feature Carousel
                    SizedBox(
                      height: 150,
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (i) => setState(() => _currentPage = i),
                        children: [
                          _buildSlide(
                            icon: Icons.how_to_reg_rounded,
                            color: const Color(0xFF059669),
                            gradientStart: const Color(0xFF064E3B),
                            title: 'Smart Attendance',
                            subtitle:
                                'Faculty marks attendance instantly — students get notified in real-time',
                          ),
                          _buildSlide(
                            icon: Icons.medical_services_rounded,
                            color: const Color(0xFFB45309),
                            gradientStart: const Color(0xFF431407),
                            title: 'Leave Management',
                            subtitle:
                                'Apply for medical leave or on-duty with instant Admin approval',
                          ),
                          _buildSlide(
                            icon: Icons.emergency_rounded,
                            color: const Color(0xFFEF4444),
                            gradientStart: const Color(0xFF450A0A),
                            title: 'SOS Emergency Alert',
                            subtitle:
                                'Triple-shake phone triggers instant SOS emergency alert to Campus Security & Student Affairs',
                          ),
                          _buildSlide(
                            icon: Icons.shield_rounded,
                            color: const Color(0xFF0284C7),
                            gradientStart: const Color(0xFF082F49),
                            title: 'Anti-Ragging & Security',
                            subtitle:
                                'Report ragging incidents & complaints directly to Campus Securities for immediate action',
                          ),
                          // --- Digital ID Card (Hidden from screen as requested, uncomment to restore) ---
                          /*
                          _buildSlide(
                            icon: Icons.badge_rounded,
                            color: const Color(0xFF7C3AED),
                            gradientStart: const Color(0xFF2E1065),
                            title: 'Digital ID Card',
                            subtitle:
                                'Carry your college identity digitally, always on your phone',
                          ),
                          */
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        4, // 4 slides: Smart Attendance, Leave Management, SOS Alert, Security & Anti-Ragging
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentPage == i ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _currentPage == i
                                ? Colors.white
                                : Colors.white24,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            // Offline timetable button at bottom
            Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const TimetablePage(studentEmail: 'guest@college.com'),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'OFFLINE MODE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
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
    );
  }

  Widget _buildRoleCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: color.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 30, color: color),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.white.withOpacity(0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlide({
    required IconData icon,
    required Color color,
    required Color gradientStart,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [gradientStart, const Color(0xFF111111)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
