import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/location_service.dart';

class SecurityDashboardPage extends StatefulWidget {
  final Map<String, dynamic> securityData;

  const SecurityDashboardPage({super.key, required this.securityData});

  @override
  State<SecurityDashboardPage> createState() => _SecurityDashboardPageState();
}

class _SecurityDashboardPageState extends State<SecurityDashboardPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const _bg = Color(0xFF0A0A0A);
  static const _card = Color(0xFF161616);
  static const _cardBorder = Color(0xFF262626);
  static const _accent = Color(0xFF0284C7); // Security Blue
  static const _accentLight = Color(0xFF38BDF8);

  String _studentSearchQuery = '';
  String _complaintsCategoryFilter = 'All'; // All, Ragging, SOS, Theft, Substance Abuse, Pending
  String _complaintsSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String get _guardName =>
      widget.securityData['name'] ?? 'Security Officer';
  String get _guardGate => widget.securityData['gate'] ?? 'Main Gate';
  String get _guardEmail => widget.securityData['email'] ?? '';

  Future<void> _makePhoneCall(String phoneNumber) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not dial $phoneNumber'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImageDialog(BuildContext context, String base64String) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                panEnabled: true,
                boundaryMargin: const EdgeInsets.all(20),
                minScale: 0.5,
                maxScale: 4,
                child: Image.memory(
                  base64Decode(base64String),
                  fit: BoxFit.contain,
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _accent.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: _accentLight,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Security Portal',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$_guardName • $_guardGate',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF059669).withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF059669).withOpacity(0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.circle, size: 8, color: Color(0xFF10B981)),
                SizedBox(width: 6),
                Text(
                  'ON DUTY',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
            tooltip: 'Logout',
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFEF4444), // Highlight with alert color
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          isScrollable: true,
          tabs: const [
            Tab(
              icon: Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
              text: 'Ragging & Complaints',
            ),
            Tab(icon: Icon(Icons.compare_arrows_rounded), text: 'Gate Movement'),
            Tab(icon: Icon(Icons.verified_user_rounded), text: 'Verify Passes'),
            Tab(icon: Icon(Icons.badge_rounded), text: 'Visitors'),
            Tab(icon: Icon(Icons.emergency_rounded), text: 'Emergency & Alerts'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Live Alert Banner if any active Ragging or SOS Emergency exists
          _buildUrgentRaggingAlertBanner(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildComplaintsTab(),
                _buildMovementLogsTab(),
                _buildVerificationTab(),
                _buildVisitorsTab(),
                _buildEmergencyTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // URGENT RAGGING / SOS ALERT BANNER
  // ==========================================
  Widget _buildUrgentRaggingAlertBanner() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('student_affairs_complaints')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final docs = snapshot.data!.docs;
        final urgentDocs = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final cat = (data['category'] ?? '').toString();
          final status = (data['status'] ?? 'Pending').toString();
          final isPending = status.toLowerCase() != 'resolved';
          final isUrgentCategory = cat == 'Ragging' || cat == 'SOS EMERGENCY';
          return isPending && isUrgentCategory;
        }).toList();

        if (urgentDocs.isEmpty) return const SizedBox.shrink();

        final count = urgentDocs.length;
        final latest = urgentDocs.first.data() as Map<String, dynamic>;
        final latestCategory = latest['category'] ?? 'RAGGING / SOS';
        final latestStudent = latest['studentName'] ?? 'A student';

        return GestureDetector(
          onTap: () {
            _tabController.animateTo(0);
          },
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF991B1B), Color(0xFFDC2626)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFDC2626).withOpacity(0.4),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.white24,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '🚨 $count ACTIVE $latestCategory ALERT',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'ACTION NEEDED',
                              style: TextStyle(
                                color: Colors.yellowAccent,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Reported by $latestStudent. Tap to open and respond immediately.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (latest['latitude'] != null && latest['longitude'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Row(
                            children: [
                              const Icon(Icons.my_location_rounded,
                                  color: Colors.yellowAccent, size: 13),
                              const SizedBox(width: 4),
                              Text(
                                'Live GPS: ${(latest['latitude'] as num).toDouble().toStringAsFixed(5)}, ${(latest['longitude'] as num).toDouble().toStringAsFixed(5)}',
                                style: const TextStyle(
                                  color: Colors.yellowAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    _tabController.animateTo(0);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFDC2626),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                  ),
                  child: const Text(
                    'VIEW',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // TAB 1: RAGGING & STUDENT COMPLAINTS
  // ==========================================
  Widget _buildComplaintsTab() {
    return Column(
      children: [
        // Search & Filter header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search input
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _cardBorder),
                ),
                child: TextField(
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    icon: const Icon(Icons.search_rounded, color: Colors.white60),
                    hintText: 'Search complaints by student name, subject, or details...',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                    border: InputBorder.none,
                    suffixIcon: _complaintsSearchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.white60),
                            onPressed: () =>
                                setState(() => _complaintsSearchQuery = ''),
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    setState(() {
                      _complaintsSearchQuery = val.trim().toLowerCase();
                    });
                  },
                ),
              ),
              const SizedBox(height: 10),

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('All', 'All Complaints'),
                    _buildFilterChip('Ragging & SOS', '🚨 Ragging & SOS', isEmergency: true),
                    _buildFilterChip('Ragging', 'Ragging'),
                    _buildFilterChip('SOS EMERGENCY', 'SOS Emergency'),
                    _buildFilterChip('Theft', 'Theft'),
                    _buildFilterChip('Substance Abuse', 'Substance Abuse'),
                    _buildFilterChip('Pending', 'Pending Only'),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Live complaints stream
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('student_affairs_complaints')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              final allDocs = snapshot.data?.docs ?? [];
              final filteredDocs = allDocs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final category = (data['category'] ?? '').toString();
                final subject = (data['subject'] ?? '').toString().toLowerCase();
                final description = (data['description'] ?? '').toString().toLowerCase();
                final studentName = (data['studentName'] ?? '').toString().toLowerCase();
                final studentEmail = (data['studentEmail'] ?? '').toString().toLowerCase();
                final status = (data['status'] ?? 'Pending').toString();

                // Category filter check
                if (_complaintsCategoryFilter == 'Ragging & SOS') {
                  if (category != 'Ragging' && category != 'SOS EMERGENCY') {
                    return false;
                  }
                } else if (_complaintsCategoryFilter == 'Pending') {
                  if (status.toLowerCase() == 'resolved') {
                    return false;
                  }
                } else if (_complaintsCategoryFilter != 'All') {
                  if (category.toLowerCase() != _complaintsCategoryFilter.toLowerCase()) {
                    return false;
                  }
                }

                // Search query check
                if (_complaintsSearchQuery.isNotEmpty) {
                  final matches = studentName.contains(_complaintsSearchQuery) ||
                      studentEmail.contains(_complaintsSearchQuery) ||
                      subject.contains(_complaintsSearchQuery) ||
                      description.contains(_complaintsSearchQuery) ||
                      category.toLowerCase().contains(_complaintsSearchQuery);
                  if (!matches) return false;
                }

                return true;
              }).toList();

              if (filteredDocs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 64,
                        color: Colors.white.withOpacity(0.2),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No complaints found matching this filter',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Student complaints will appear here in real-time',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: filteredDocs.length,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemBuilder: (context, index) {
                  final doc = filteredDocs[index];
                  final docId = doc.id;
                  final data = doc.data() as Map<String, dynamic>;

                  final studentEmail = data['studentEmail'] ?? 'Unknown';
                  final studentName = data['studentName'] ?? 'Student';
                  final category = data['category'] ?? 'General';
                  final subject = data['subject'] ?? 'No Subject';
                  final description = data['description'] ?? 'No Description';
                  final evidenceImage = data['evidenceImage'] as String?;
                  final timestamp = data['timestamp'] as Timestamp?;
                  final status = data['status'] ?? 'Pending';
                  final securityActionNote = data['securityActionNote'] as String?;
                  final securityOfficer = data['securityOfficer'] as String?;
                  final lat = data['latitude'] is num
                      ? (data['latitude'] as num).toDouble()
                      : double.tryParse(data['latitude']?.toString() ?? '');
                  final lng = data['longitude'] is num
                      ? (data['longitude'] as num).toDouble()
                      : double.tryParse(data['longitude']?.toString() ?? '');
                  final mapsUrl = data['mapsUrl'] as String?;
                  final locationAccuracy =
                      (data['locationAccuracy'] as num?)?.toDouble();
                  final locationDescription =
                      data['locationDescription'] as String?;
                  final liveTrackingActive = data['liveTrackingActive'] == true;
                  final isResolved = status == 'Resolved';

                  final isRagging = category == 'Ragging';
                  final isSOS = category == 'SOS EMERGENCY';
                  final isCritical = isRagging || isSOS;

                  String dateString = 'Recent';
                  if (timestamp != null) {
                    final date = timestamp.toDate();
                    dateString = DateFormat('dd MMM yyyy • hh:mm a').format(date);
                  }

                  Color cardBorderColor;
                  Color categoryBadgeColor;
                  IconData categoryIcon;

                  if (isSOS) {
                    cardBorderColor = const Color(0xFFEF4444);
                    categoryBadgeColor = const Color(0xFFDC2626);
                    categoryIcon = Icons.warning_rounded;
                  } else if (isRagging) {
                    cardBorderColor = const Color(0xFFDC2626);
                    categoryBadgeColor = const Color(0xFFDC2626);
                    categoryIcon = Icons.report_problem_rounded;
                  } else if (category == 'Theft') {
                    cardBorderColor = const Color(0xFFD97706);
                    categoryBadgeColor = const Color(0xFFD97706);
                    categoryIcon = Icons.front_hand_rounded;
                  } else if (category == 'Substance Abuse') {
                    cardBorderColor = const Color(0xFF7C3AED);
                    categoryBadgeColor = const Color(0xFF7C3AED);
                    categoryIcon = Icons.smoking_rooms_rounded;
                  } else {
                    cardBorderColor = _cardBorder;
                    categoryBadgeColor = _accent;
                    categoryIcon = Icons.error_outline_rounded;
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isCritical
                          ? const Color(0xFF1E1010) // Reddish dark background
                          : _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: cardBorderColor,
                        width: isCritical ? 1.5 : 1.0,
                      ),
                      boxShadow: isCritical
                          ? [
                              BoxShadow(
                                color: const Color(0xFFDC2626).withOpacity(0.18),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Critical Alert Bar for Ragging & SOS
                        if (isCritical) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626).withOpacity(0.25),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFEF4444).withOpacity(0.6),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.warning_rounded,
                                  color: Color(0xFFEF4444),
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isRagging
                                        ? '⚠️ ANTI-RAGGING COMPLAINT — URGENT CAMPUS SAFETY ISSUE'
                                        : '🚨 SOS EMERGENCY — IMMEDIATE RESPONSE REQUIRED',
                                    style: const TextStyle(
                                      color: Color(0xFFEF4444),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Header with Category & Status
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: categoryBadgeColor.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                categoryIcon,
                                color: categoryBadgeColor,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: categoryBadgeColor,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          category.toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _buildStatusBadge(status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    subject,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Student Info
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.person_outline_rounded,
                                size: 16,
                                color: Colors.white60,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '$studentName • $studentEmail',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.phone_rounded,
                                  size: 16,
                                  color: Color(0xFF10B981),
                                ),
                                tooltip: 'Contact Student',
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                                onPressed: () =>
                                    _contactStudent(studentName, studentEmail),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Description
                        Text(
                          description,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),

                        // Evidence Image if uploaded
                        if (evidenceImage != null) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _showImageDialog(context, evidenceImage),
                            icon: const Icon(
                              Icons.image_rounded,
                              size: 18,
                              color: Color(0xFF38BDF8),
                            ),
                            label: const Text(
                              'View Uploaded Proof / Evidence',
                              style: TextStyle(
                                color: Color(0xFF38BDF8),
                                fontSize: 13,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF38BDF8)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],

                        // Student Live GPS Location Card
                        if (lat != null && lng != null) ...[
                          const SizedBox(height: 12),
                          if (isResolved || !liveTrackingActive) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF059669).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.5),
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle_rounded,
                                      color: Color(0xFF10B981), size: 18),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Action Resolved — Live Location Tracking Stopped',
                                      style: TextStyle(
                                        color: Color(0xFF10B981),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        LocationService().openMap(lat, lng),
                                    child: const Text('View Last GPS',
                                        style: TextStyle(
                                            color: Color(0xFF38BDF8),
                                            fontSize: 11)),
                                  ),
                                ],
                              ),
                            ),
                          ] else ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFEF4444).withValues(alpha: 0.5),
                                  width: 1.2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFEF4444),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.my_location_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'STUDENT LIVE GPS LOCATION',
                                        style: TextStyle(
                                          color: Color(0xFFEF4444),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (locationAccuracy != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.black45,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '±${locationAccuracy.toStringAsFixed(1)}m precision',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.pin_drop_rounded,
                                          color: Colors.white70, size: 16),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Coordinates: ${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (locationDescription != null &&
                                      locationDescription.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          top: 3, left: 22),
                                      child: Text(
                                        locationDescription,
                                        style: const TextStyle(
                                            color: Colors.white60, fontSize: 11),
                                      ),
                                    ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFDC2626),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(Icons.navigation_rounded,
                                          size: 18),
                                      label: const Text(
                                        'Open Google Maps & Navigate to Student',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      onPressed: () async {
                                        final ok = await LocationService()
                                            .openMap(lat, lng);
                                        if (!ok && context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'GPS: $lat, $lng (Could not open external map app)'),
                                              backgroundColor: Colors.red,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],

                        // Security Action Note if already recorded
                        if (securityActionNote != null &&
                            securityActionNote.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF0284C7).withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.security,
                                  size: 16,
                                  color: Color(0xFF38BDF8),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Security Action Note (By ${securityOfficer ?? 'Security'}):',
                                        style: const TextStyle(
                                          color: Color(0xFF38BDF8),
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        securityActionNote,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),

                        // Timestamp & Action buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              dateString,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.4),
                                fontSize: 11,
                              ),
                            ),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _contactStudent(studentName, studentEmail),
                                  icon: const Icon(
                                    Icons.call,
                                    size: 14,
                                    color: Color(0xFF10B981),
                                  ),
                                  label: const Text(
                                    'Call Student',
                                    style: TextStyle(
                                      color: Color(0xFF10B981),
                                      fontSize: 12,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Color(0xFF10B981),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _showUpdateComplaintDialog(
                                    docId: docId,
                                    category: category,
                                    studentName: studentName,
                                    currentStatus: status,
                                    existingNote: securityActionNote,
                                  ),
                                  icon: const Icon(
                                    Icons.edit_note_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Take Action',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isCritical
                                        ? const Color(0xFFDC2626)
                                        : _accent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String key, String label, {bool isEmergency = false}) {
    final isSelected = _complaintsCategoryFilter == key;
    return GestureDetector(
      onTap: () {
        setState(() {
          _complaintsCategoryFilter = key;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isEmergency ? const Color(0xFFDC2626) : _accent)
              : _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isEmergency
                    ? const Color(0xFFDC2626).withOpacity(0.5)
                    : _cardBorder),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color badgeColor;
    String label = status;

    switch (status.toLowerCase()) {
      case 'resolved':
        badgeColor = const Color(0xFF059669);
        break;
      case 'under investigation':
      case 'security dispatched':
        badgeColor = const Color(0xFF2563EB);
        break;
      case 'action taken':
        badgeColor = const Color(0xFFD97706);
        break;
      default:
        badgeColor = const Color(0xFFDC2626);
        label = 'Pending';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withOpacity(0.5)),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: badgeColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _contactStudent(String studentName, String studentEmail) async {
    try {
      final studentQuery = await _firestore
          .collection('students')
          .where('email', isEqualTo: studentEmail.trim().toLowerCase())
          .get();

      String? phone;
      if (studentQuery.docs.isNotEmpty) {
        final data = studentQuery.docs.first.data();
        phone = data['mobile'] as String?;
      }

      if (!mounted) return;

      if (phone != null && phone.trim().isNotEmpty) {
        _makePhoneCall(phone.trim());
      } else {
        // Show dialog with email and control room options
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: _card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: _cardBorder),
            ),
            title: Text(
              'Contact $studentName',
              style: const TextStyle(color: Colors.white),
            ),
            content: Text(
              'Direct phone not listed in profile.\n\nEmail: $studentEmail\n\nYou can also contact the Campus Control Room to dispatch an officer immediately.',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _makePhoneCall('9876543210');
                },
                icon: const Icon(Icons.call, size: 16),
                label: const Text('Call Security Desk'),
                style: ElevatedButton.styleFrom(backgroundColor: _accent),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error finding student contact: $e')),
        );
      }
    }
  }

  void _showUpdateComplaintDialog({
    required String docId,
    required String category,
    required String studentName,
    required String currentStatus,
    String? existingNote,
  }) {
    final noteController = TextEditingController(text: existingNote ?? '');
    String selectedStatus = currentStatus.toLowerCase() == 'pending'
        ? 'Under Investigation'
        : currentStatus;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _cardBorder),
              ),
              title: Row(
                children: [
                  const Icon(Icons.security, color: _accentLight),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Security Action: $category',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reported by $studentName',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Update Complaint Status',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: [
                        'Pending',
                        'Under Investigation',
                        'Security Dispatched',
                        'Action Taken',
                        'Resolved'
                      ].contains(selectedStatus)
                          ? selectedStatus
                          : 'Under Investigation',
                      dropdownColor: const Color(0xFF222222),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Pending',
                          child: Text('Pending Review'),
                        ),
                        DropdownMenuItem(
                          value: 'Security Dispatched',
                          child: Text('🚨 Security Dispatched to Scene'),
                        ),
                        DropdownMenuItem(
                          value: 'Under Investigation',
                          child: Text('🔍 Under Investigation'),
                        ),
                        DropdownMenuItem(
                          value: 'Action Taken',
                          child: Text('⚡ Action Taken / Managed'),
                        ),
                        DropdownMenuItem(
                          value: 'Resolved',
                          child: Text('✅ Resolved / Closed'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: noteController,
                      maxLines: 3,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Security Officer Action Notes',
                        hintText:
                            'e.g. Guard team dispatched to 2nd floor; student secured, reported to HOD.',
                        hintStyle: TextStyle(color: Colors.white30),
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      final isResolved = selectedStatus == 'Resolved';
                      final Map<String, dynamic> updateData = {
                        'status': selectedStatus,
                        'securityActionNote': noteController.text.trim(),
                        'securityOfficer': _guardName,
                        'securityGate': _guardGate,
                        'securityActionTime': FieldValue.serverTimestamp(),
                      };
                      if (isResolved) {
                        updateData['liveTrackingActive'] = false;
                        updateData['resolvedAt'] = FieldValue.serverTimestamp();
                      }
                      await _firestore
                          .collection('student_affairs_complaints')
                          .doc(docId)
                          .update(updateData);

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ Complaint status updated by Security!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error updating: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                  ),
                  child: const Text(
                    'Save Action',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // TAB 2: GATE MOVEMENT LOGS
  // ==========================================
  Widget _buildMovementLogsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showAddMovementDialog(isEntry: true),
                  icon: const Icon(Icons.login_rounded, color: Colors.white),
                  label: const Text(
                    'Log Entry',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showAddMovementDialog(isEntry: false),
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  label: const Text(
                    'Log Exit',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Gate Movements',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Gate: $_guardGate',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('gate_movement_logs')
                .orderBy('timestamp', descending: true)
                .limit(50)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error loading logs: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 64,
                        color: Colors.white.withOpacity(0.2),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No gate movements logged yet',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Use "Log Entry" or "Log Exit" to record activity',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: docs.length,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final isEntry = (data['type'] ?? 'entry') == 'entry';
                  final timeStr = data['timestamp'] != null
                      ? (data['timestamp'] as Timestamp).toDate()
                      : DateTime.now();
                  final formattedTime =
                      DateFormat('dd MMM • hh:mm a').format(timeStr);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _cardBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isEntry
                                ? const Color(0xFF059669).withOpacity(0.18)
                                : const Color(0xFFDC2626).withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isEntry ? Icons.login_rounded : Icons.logout_rounded,
                            color: isEntry
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      data['name'] ?? 'Unknown Person',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isEntry
                                          ? const Color(0xFF059669)
                                          : const Color(0xFFDC2626),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isEntry ? 'ENTRY' : 'EXIT',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  if (data['role'] != null)
                                    Text(
                                      'Role: ${data['role']}',
                                      style: TextStyle(
                                        color: _accentLight.withOpacity(0.9),
                                        fontSize: 12,
                                      ),
                                    ),
                                  if (data['idNumber'] != null &&
                                      (data['idNumber'] as String).isNotEmpty)
                                    Text(
                                      'ID: ${data['idNumber']}',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 12,
                                      ),
                                    ),
                                  if (data['vehicleNo'] != null &&
                                      (data['vehicleNo'] as String).isNotEmpty)
                                    Text(
                                      'Vehicle: ${data['vehicleNo']}',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                              if (data['purpose'] != null &&
                                  (data['purpose'] as String).isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Purpose: ${data['purpose']}',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    formattedTime,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.4),
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    '${data['gate'] ?? _guardGate} • By ${data['guardName'] ?? _guardName}',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.35),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAddMovementDialog({required bool isEntry}) {
    final nameController = TextEditingController();
    final idController = TextEditingController();
    final purposeController = TextEditingController();
    final vehicleController = TextEditingController();
    String selectedRole = 'Student';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _cardBorder),
              ),
              title: Row(
                children: [
                  Icon(
                    isEntry ? Icons.login_rounded : Icons.logout_rounded,
                    color: isEntry
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isEntry ? 'Record Gate Entry' : 'Record Gate Exit',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Category',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: ['Student', 'Faculty', 'Staff', 'Visitor'].map((role) {
                        final isSelected = selectedRole == role;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setDialogState(() => selectedRole = role),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? _accent : Colors.black45,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected ? _accentLight : _cardBorder,
                                ),
                              ),
                              child: Text(
                                role,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white60,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: _accentLight),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: idController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: selectedRole == 'Student'
                            ? 'Roll No / Email'
                            : 'ID / Email / Phone',
                        labelStyle: const TextStyle(color: Colors.white70),
                        border: const OutlineInputBorder(),
                        focusedBorder: const OutlineInputBorder(
                          borderSide: BorderSide(color: _accentLight),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: purposeController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Reason / Purpose',
                        hintText: 'e.g. Leave pass, Market, Lunch, End of Day',
                        hintStyle: TextStyle(color: Colors.white30),
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: _accentLight),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: vehicleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Vehicle / Bike No. (Optional)',
                        hintText: 'e.g. MH 12 AB 1234',
                        hintStyle: TextStyle(color: Colors.white30),
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: _accentLight),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter name'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    try {
                      await _firestore.collection('gate_movement_logs').add({
                        'type': isEntry ? 'entry' : 'exit',
                        'role': selectedRole,
                        'name': nameController.text.trim(),
                        'idNumber': idController.text.trim(),
                        'purpose': purposeController.text.trim(),
                        'vehicleNo': vehicleController.text.trim(),
                        'gate': _guardGate,
                        'guardName': _guardName,
                        'guardEmail': _guardEmail,
                        'timestamp': FieldValue.serverTimestamp(),
                      });

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '✅ ${isEntry ? "Entry" : "Exit"} recorded for ${nameController.text.trim()}',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error saving: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEntry
                        ? const Color(0xFF059669)
                        : const Color(0xFFDC2626),
                  ),
                  child: Text(
                    isEntry ? 'Log Entry' : 'Log Exit',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // TAB 3: VERIFY STUDENTS & APPROVED OUT-PASSES
  // ==========================================
  Widget _buildVerificationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _cardBorder),
            ),
            child: TextField(
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                icon: const Icon(Icons.search_rounded, color: _accentLight),
                hintText: 'Search student by name or email...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                border: InputBorder.none,
                suffixIcon: _studentSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white60),
                        onPressed: () =>
                            setState(() => _studentSearchQuery = ''),
                      )
                    : null,
              ),
              onChanged: (val) {
                setState(() {
                  _studentSearchQuery = val.trim().toLowerCase();
                });
              },
            ),
          ),
          const SizedBox(height: 16),

          // Search results from students collection if query is not empty
          if (_studentSearchQuery.isNotEmpty) ...[
            const Text(
              'Enrolled Student Matches',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('students').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final email = (data['email'] ?? '').toString().toLowerCase();
                  return name.contains(_studentSearchQuery) ||
                      email.contains(_studentSearchQuery);
                }).toList();

                if (docs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No students found matching "$_studentSearchQuery"',
                      style: TextStyle(color: Colors.white.withOpacity(0.5)),
                    ),
                  );
                }

                return Column(
                  children: docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF059669).withOpacity(0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                const Color(0xFF059669).withOpacity(0.2),
                            child: Text(
                              (data['name']?[0] ?? 'S').toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFF10B981),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      data['name'] ?? 'Unknown',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF059669),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'ENROLLED',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  'Email: ${data['email'] ?? 'N/A'}',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 12,
                                  ),
                                ),
                                if (data['mobile'] != null &&
                                    (data['mobile'] as String).isNotEmpty)
                                  Text(
                                    'Mobile: ${data['mobile']}',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.6),
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.logout_rounded,
                              color: Color(0xFFEF4444),
                            ),
                            tooltip: 'Log Exit for this student',
                            onPressed: () {
                              _logQuickPassMovement(
                                name: data['name'] ?? '',
                                idOrEmail: data['email'] ?? '',
                                reason: 'Student verified exit',
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 20),
          ],

          // Approved Leaves section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Approved Leaves & Out-Passes',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'LIVE PASSES',
                  style: TextStyle(
                    color: _accentLight,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Students with officially approved medical or on-duty leaves permitted to pass the gate',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('leaveApplications')
                .where('status', isEqualTo: 'approved')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _cardBorder),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 48,
                          color: Colors.white.withOpacity(0.2),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No approved out-passes currently',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final studentName = data['studentName'] ?? 'Unknown Student';
                  final studentEmail = data['studentEmail'] ?? '';
                  final date = data['date'] ?? '';
                  final subject = data['subject'] ?? '';
                  final timeSlot = data['timeSlot'] ?? '';
                  final type = data['type'] ?? 'leave';
                  final reason = data['reason'] ?? 'No reason';
                  final facultyName = data['facultyName'] ?? 'Faculty';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF059669).withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF059669).withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF10B981),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    studentName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    studentEmail,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.5),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF059669),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                type.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '📅 Date: $date • Slot: $timeSlot',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '📚 Subject: $subject',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '📝 Reason: $reason',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '✍️ Approved by: $facultyName',
                                style: const TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              _logQuickPassMovement(
                                name: studentName,
                                idOrEmail: studentEmail,
                                reason: 'Approved $type Pass ($subject)',
                              );
                            },
                            icon: const Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            label: const Text(
                              'Verify & Log Gate Exit',
                              style: TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _logQuickPassMovement({
    required String name,
    required String idOrEmail,
    required String reason,
  }) async {
    try {
      await _firestore.collection('gate_movement_logs').add({
        'type': 'exit',
        'role': 'Student',
        'name': name,
        'idNumber': idOrEmail,
        'purpose': reason,
        'vehicleNo': 'Pass Verified',
        'gate': _guardGate,
        'guardName': _guardName,
        'guardEmail': _guardEmail,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Gate exit logged for $name'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ==========================================
  // TAB 4: VISITOR MANAGEMENT
  // ==========================================
  Widget _buildVisitorsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: () => _showAddVisitorDialog(),
            icon: const Icon(Icons.person_add_rounded, color: Colors.white),
            label: const Text(
              'Register New Visitor',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Campus Visitors Log',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Today\'s Visitors',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('visitor_records')
                .orderBy('inTime', descending: true)
                .limit(40)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        size: 64,
                        color: Colors.white.withOpacity(0.2),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No visitors registered today',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap "Register New Visitor" when guests arrive',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: docs.length,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final docId = docs[index].id;
                  final status = data['status'] ?? 'inside';
                  final isInside = status == 'inside';
                  final inTime = data['inTime'] != null
                      ? (data['inTime'] as Timestamp).toDate()
                      : DateTime.now();
                  final inTimeStr = DateFormat('hh:mm a').format(inTime);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isInside
                            ? _accent.withOpacity(0.4)
                            : _cardBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isInside
                                  ? _accent.withOpacity(0.2)
                                  : Colors.white10,
                              child: Icon(
                                Icons.person,
                                color: isInside ? _accentLight : Colors.white38,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['name'] ?? 'Visitor',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    '📞 ${data['phone'] ?? 'No Phone'}',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.6),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isInside
                                    ? const Color(0xFF059669)
                                    : Colors.white24,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isInside ? 'INSIDE CAMPUS' : 'EXITED',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.black38,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🤝 Visiting: ${data['meetingPerson'] ?? 'N/A'}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '📝 Purpose: ${data['purpose'] ?? 'General Visit'}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              if (data['vehicleNo'] != null &&
                                  (data['vehicleNo'] as String).isNotEmpty)
                                Text(
                                  '🚗 Vehicle: ${data['vehicleNo']}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              Text(
                                '⏱️ Entry Time: $inTimeStr • Gate: ${data['gate'] ?? _guardGate}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                  fontSize: 12,
                                ),
                              ),
                              if (!isInside && data['exitTime'] != null) ...[
                                Text(
                                  '🚪 Exit Time: ${DateFormat('hh:mm a').format((data['exitTime'] as Timestamp).toDate())}',
                                  style: const TextStyle(
                                    color: Color(0xFFEF4444),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (isInside) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _markVisitorExit(docId, data['name']),
                              icon: const Icon(
                                Icons.exit_to_app_rounded,
                                size: 18,
                                color: Color(0xFFEF4444),
                              ),
                              label: const Text(
                                'Mark Visitor Exit',
                                style: TextStyle(color: Color(0xFFEF4444)),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFFEF4444)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showAddVisitorDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final meetingCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();
    final vehicleCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: _cardBorder),
          ),
          title: const Row(
            children: [
              Icon(Icons.badge_rounded, color: _accentLight),
              SizedBox(width: 10),
              Text(
                'Register Visitor',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Visitor Full Name *',
                    labelStyle: TextStyle(color: Colors.white70),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Phone Number *',
                    labelStyle: TextStyle(color: Colors.white70),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: meetingCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Person to Meet *',
                    hintText: 'e.g. Dr. Ramesh / Student Name',
                    hintStyle: TextStyle(color: Colors.white30),
                    labelStyle: TextStyle(color: Colors.white70),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: purposeCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Purpose of Visit',
                    hintText: 'e.g. Admission Enquiry, Parent, Vendor',
                    hintStyle: TextStyle(color: Colors.white30),
                    labelStyle: TextStyle(color: Colors.white70),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: vehicleCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Number (Optional)',
                    hintText: 'e.g. TN 01 AB 1234',
                    hintStyle: TextStyle(color: Colors.white30),
                    labelStyle: TextStyle(color: Colors.white70),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty ||
                    meetingCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please fill all required fields (*)'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }

                try {
                  await _firestore.collection('visitor_records').add({
                    'name': nameCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'meetingPerson': meetingCtrl.text.trim(),
                    'purpose': purposeCtrl.text.trim().isEmpty
                        ? 'General Visit'
                        : purposeCtrl.text.trim(),
                    'vehicleNo': vehicleCtrl.text.trim(),
                    'gate': _guardGate,
                    'guardName': _guardName,
                    'status': 'inside',
                    'inTime': FieldValue.serverTimestamp(),
                  });

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ Visitor ${nameCtrl.text.trim()} registered!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error registering visitor: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: _accent),
              child: const Text('Register', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _markVisitorExit(String docId, String? name) async {
    try {
      await _firestore.collection('visitor_records').doc(docId).update({
        'status': 'exited',
        'exitTime': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Exit marked for ${name ?? 'Visitor'}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ==========================================
  // TAB 5: EMERGENCY & ALERTS
  // ==========================================
  Widget _buildEmergencyTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Emergency Call Hotlines
          const Text(
            'Emergency Helplines',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          _buildEmergencyCard(
            title: 'Campus Security Control Room',
            subtitle: 'Main Security Office • Gate 1',
            phone: '9876543210',
            icon: Icons.shield_rounded,
            color: const Color(0xFF0284C7),
          ),
          const SizedBox(height: 10),
          _buildEmergencyCard(
            title: 'Campus Ambulance & Medical Centre',
            subtitle: 'Health & First Aid Center',
            phone: '108',
            icon: Icons.medical_services_rounded,
            color: const Color(0xFFDC2626),
          ),
          const SizedBox(height: 10),
          _buildEmergencyCard(
            title: 'Police Emergency Helpline',
            subtitle: 'Nearest Local Station Control Room',
            phone: '112',
            icon: Icons.local_police_rounded,
            color: const Color(0xFF2563EB),
          ),
          const SizedBox(height: 10),
          _buildEmergencyCard(
            title: 'Fire Safety Helpline',
            subtitle: 'Emergency Fire Department',
            phone: '101',
            icon: Icons.local_fire_department_rounded,
            color: const Color(0xFFEA580C),
          ),
          const SizedBox(height: 24),

          // Incident / Security Alert broadcast
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Security Incidents & Alerts',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showBroadcastAlertDialog(),
                icon: const Icon(Icons.add_alert_rounded, size: 16),
                label: const Text('Report Alert'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('security_alerts')
                .orderBy('timestamp', descending: true)
                .limit(20)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _cardBorder),
                  ),
                  child: Center(
                    child: Text(
                      'No active security alerts reported',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final severity = (data['severity'] ?? 'medium').toLowerCase();
                  final isHigh = severity == 'high' || severity == 'urgent';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isHigh
                            ? const Color(0xFFDC2626)
                            : const Color(0xFFD97706),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: isHigh
                                  ? const Color(0xFFEF4444)
                                  : const Color(0xFFF59E0B),
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                data['title'] ?? 'Security Alert',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isHigh
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFFD97706),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                severity.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data['description'] ?? '',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Location: ${data['location'] ?? _guardGate}',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              'Reported by: ${data['guardName'] ?? _guardName}',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.4),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyCard({
    required String title,
    required String subtitle,
    required String phone,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => _makePhoneCall(phone),
            icon: const Icon(Icons.call, size: 16, color: Colors.white),
            label: Text(
              phone,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBroadcastAlertDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final locationCtrl = TextEditingController(text: _guardGate);
    String severity = 'Medium';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _cardBorder),
              ),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
                  SizedBox(width: 10),
                  Text(
                    'Report Security Incident',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Incident Title *',
                        hintText: 'e.g. Unauthorized entry attempt, Lost ID',
                        hintStyle: TextStyle(color: Colors.white30),
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Location / Gate *',
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Severity Level',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: ['Low', 'Medium', 'High'].map((level) {
                        final isSel = severity == level;
                        final color = level == 'High'
                            ? const Color(0xFFDC2626)
                            : (level == 'Medium'
                                ? const Color(0xFFD97706)
                                : const Color(0xFF059669));
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => severity = level),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSel ? color : Colors.black45,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSel ? color : _cardBorder,
                                ),
                              ),
                              child: Text(
                                level,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isSel ? Colors.white : Colors.white60,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Description / Details',
                        labelStyle: TextStyle(color: Colors.white70),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter an incident title'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    try {
                      await _firestore.collection('security_alerts').add({
                        'title': titleCtrl.text.trim(),
                        'location': locationCtrl.text.trim(),
                        'severity': severity,
                        'description': descCtrl.text.trim(),
                        'guardName': _guardName,
                        'guardEmail': _guardEmail,
                        'timestamp': FieldValue.serverTimestamp(),
                      });

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ Security alert submitted!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                  ),
                  child: const Text('Submit Alert', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
