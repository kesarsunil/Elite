import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:async';
import '../services/notification_service.dart';

class StudentAffairsPage extends StatefulWidget {
  const StudentAffairsPage({super.key});

  @override
  State<StudentAffairsPage> createState() => _StudentAffairsPageState();
}

class _StudentAffairsPageState extends State<StudentAffairsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  StreamSubscription? _notificationListener;

  @override
  void initState() {
    super.initState();
    _listenForPendingNotifications();
  }

  void _listenForPendingNotifications() {
    _notificationListener = _firestore
        .collection('pendingNotifications')
        .where('targetRole', isEqualTo: 'student_affairs')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((snapshot) async {
      for (var doc in snapshot.docs) {
        final data = doc.data();

        // Show local notification
        await _notificationService.sendNotification(
          title: data['title'] ?? 'New Notification',
          body: data['body'] ?? '',
          payload: 'student_affairs_alert',
        );

        // Mark as delivered
        await doc.reference.update({'status': 'delivered'});
      }
    });
  }

  @override
  void dispose() {
    _notificationListener?.cancel();
    super.dispose();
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
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: const Text('Student Affairs'),
        backgroundColor: const Color(0xFF0A0A0A),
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
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('student_affairs_complaints')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No complaints found.',
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              final studentEmail = data['studentEmail'] ?? 'Unknown';
              final studentName = data['studentName'] ?? 'Student';
              final category = data['category'] ?? 'General';
              final subject = data['subject'] ?? 'No Subject';
              final description = data['description'] ?? 'No Description';
              final evidenceImage = data['evidenceImage'] as String?;
              final timestamp = data['timestamp'] as Timestamp?;
              
              String dateString = 'Unknown Date';
              if (timestamp != null) {
                final date = timestamp.toDate();
                dateString = '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
              }

              final isSOS = category == 'SOS EMERGENCY';

              return Card(
                color: isSOS ? Colors.red.withOpacity(0.1) : const Color(0xFF1A1A1A),
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: isSOS ? Colors.red : Colors.white.withOpacity(0.1)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSOS ? Colors.red.withOpacity(0.2) : const Color(0xFFD97706).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isSOS ? Icons.warning_rounded : Icons.report_problem_rounded,
                              color: isSOS ? Colors.redAccent : const Color(0xFFD97706),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isSOS ? '🚨 $category 🚨' : '[$category] $subject',
                                  style: TextStyle(
                                    color: isSOS ? Colors.redAccent : Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$studentName ($studentEmail)',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.6),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        description,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      if (evidenceImage != null) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () {
                            _showImageDialog(context, evidenceImage);
                          },
                          icon: const Icon(Icons.image_rounded, color: Color(0xFFD97706)),
                          label: const Text('View Proof', style: TextStyle(color: Color(0xFFD97706))),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFD97706)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          dateString,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
