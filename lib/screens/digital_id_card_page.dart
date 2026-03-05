import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';

class DigitalIdCardPage extends StatefulWidget {
  final Map<String, dynamic> userData;

  const DigitalIdCardPage({super.key, required this.userData});

  @override
  State<DigitalIdCardPage> createState() => _DigitalIdCardPageState();
}

class _DigitalIdCardPageState extends State<DigitalIdCardPage> {
  bool _canAccess = false;
  bool _isChecking = true;
  DateTime? _lastAccessDate;
  String _idNumber = '';
  String _address = '';

  @override
  void initState() {
    super.initState();
    _checkMonthlyAccess();
    _generateIdNumber();
    _loadAddress();
  }

  void _generateIdNumber() {
    // Generate ID: YEAR + Random 6 digits
    final year = DateTime.now().year;
    final random = Random().nextInt(900000) + 100000; // 6-digit random
    setState(() {
      _idNumber = 'ID$year$random';
    });
  }

  Future<void> _loadAddress() async {
    // You can modify this to load from Firestore if stored
    setState(() {
      _address = widget.userData['address'] ?? 'Not Provided';
    });
  }

  Future<void> _checkMonthlyAccess() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'id_card_access_${widget.userData['email']}';
    final lastAccessStr = prefs.getString(key);

    if (lastAccessStr != null) {
      _lastAccessDate = DateTime.parse(lastAccessStr);
      final now = DateTime.now();

      // Check if last access was in the same month
      final isSameMonth =
          _lastAccessDate!.year == now.year &&
          _lastAccessDate!.month == now.month;

      setState(() {
        _canAccess = !isSameMonth;
        _isChecking = false;
      });
    } else {
      setState(() {
        _canAccess = true;
        _isChecking = false;
      });
    }
  }

  Future<void> _recordAccess() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'id_card_access_${widget.userData['email']}';
    await prefs.setString(key, DateTime.now().toIso8601String());

    setState(() {
      _canAccess = false;
      _lastAccessDate = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital ID Card'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isChecking
          ? const Center(child: CircularProgressIndicator())
          : _canAccess
          ? _buildIdCard()
          : _buildAccessDenied(),
    );
  }

  Widget _buildAccessDenied() {
    final nextAccessDate = DateTime(
      _lastAccessDate!.year,
      _lastAccessDate!.month + 1,
      1,
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_clock,
                size: 100,
                color: Colors.red.shade400,
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              'Monthly Access Limit Reached',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'For security purposes, ID card can only be accessed once per month',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    'Last Accessed',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_lastAccessDate!.day}/${_lastAccessDate!.month}/${_lastAccessDate!.year}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Next Access Available',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${nextAccessDate.day}/${nextAccessDate.month}/${nextAccessDate.year}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade700,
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

  Widget _buildIdCard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.orange.shade700),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'One-time access per month for emergency use only',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          // ID Card Design
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.indigo.shade700, Colors.indigo.shade900],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.indigo.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.school, size: 50, color: Colors.white),
                      const SizedBox(height: 8),
                      const Text(
                        'STUDENT ID CARD',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Academic Year ${DateTime.now().year}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Student Photo Placeholder
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.indigo.shade100,
                    child: Icon(
                      Icons.person,
                      size: 70,
                      color: Colors.indigo.shade700,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Student Details
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildIdField('ID NUMBER', _idNumber),
                      const SizedBox(height: 12),
                      _buildIdField('NAME', widget.userData['name'] ?? 'N/A'),
                      const SizedBox(height: 12),
                      _buildIdField('EMAIL', widget.userData['email'] ?? 'N/A'),
                      const SizedBox(height: 12),
                      _buildIdField(
                        'MOBILE',
                        widget.userData['mobile'] ?? 'Not Provided',
                      ),
                      const SizedBox(height: 12),
                      _buildIdField('ADDRESS', _address),
                      const SizedBox(height: 12),
                      _buildIdField(
                        'VALID UNTIL',
                        '31/12/${DateTime.now().year}',
                      ),
                    ],
                  ),
                ),
                // QR Code Placeholder
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.qr_code,
                          size: 80,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Scan for verification',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Access'),
                  content: const Text(
                    'This will record your access and prevent viewing again until next month. Continue?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _recordAccess();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                      ),
                      child: const Text('Confirm'),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.check_circle),
            label: const Text('Confirm Access & Lock'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              textStyle: const TextStyle(fontSize: 16),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Screenshot or save this ID card before confirming',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildIdField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
