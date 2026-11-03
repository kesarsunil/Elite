import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

class HODCreditClaimsTab extends StatefulWidget {
  const HODCreditClaimsTab({super.key});

  @override
  State<HODCreditClaimsTab> createState() => _HODCreditClaimsTabState();
}

class _HODCreditClaimsTabState extends State<HODCreditClaimsTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _updateClaimStatus(String docId, String status, String studentEmail, {String? reason}) async {
    await _firestore.collection('credit_claims').doc(docId).update({
      'status': status,
      if (reason != null) 'rejectionReason': reason,
    });
    
    // Notify the student
    await _firestore.collection('pendingNotifications').add({
      'studentEmail': studentEmail,
      'title': 'Credit Claim $status',
      'body': reason != null ? 'Your claim was $status. Reason: $reason' : 'Your credit claim has been $status.',
      'status': 'pending',
      'type': 'credit_claim',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  void _showRejectDialog(String docId, String studentEmail) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Reject Claim', style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: reasonController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Reason for rejection',
              labelStyle: TextStyle(color: Colors.white70),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (reasonController.text.isNotEmpty) {
                  await _updateClaimStatus(docId, 'Rejected', studentEmail, reason: reasonController.text);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Reject', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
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
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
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
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('credit_claims').orderBy('timestamp', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final claims = snapshot.data?.docs ?? [];
        if (claims.isEmpty) {
          return const Center(child: Text('No credit claims submitted.', style: TextStyle(color: Colors.white54)));
        }

        return ListView.builder(
          itemCount: claims.length,
          padding: const EdgeInsets.all(16),
          itemBuilder: (context, index) {
            final doc = claims[index];
            final claim = doc.data() as Map<String, dynamic>;
            final status = claim['status'] ?? 'Pending';
            
            return Card(
              color: const Color(0xFF1A1A1A),
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: status == 'Pending' ? Colors.orange : (status == 'Approved' ? Colors.green : Colors.red), width: 1),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Student: ${claim['studentName']} (${claim['studentEmail']})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Event: ${claim['eventName']}', style: const TextStyle(color: Colors.white70)),
                    Text('Credits: ${claim['credits']}', style: const TextStyle(color: Colors.white70)),
                    Text('Course: ${claim['courseName']}', style: const TextStyle(color: Colors.white70)),
                    Text('Club: ${claim['clubName']}', style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Text('Status: $status', style: TextStyle(color: status == 'Pending' ? Colors.orange : (status == 'Approved' ? Colors.green : Colors.red), fontWeight: FontWeight.bold)),
                    
                    if (claim['proofImage'] != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _showImageDialog(context, claim['proofImage']),
                        icon: const Icon(Icons.image, color: Colors.blue),
                        label: const Text('View Proof', style: TextStyle(color: Colors.blue)),
                      ),
                    ],

                    if (status == 'Pending') ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _showRejectDialog(doc.id, claim['studentEmail']),
                            child: const Text('Reject', style: TextStyle(color: Colors.red)),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => _updateClaimStatus(doc.id, 'Approved', claim['studentEmail']),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            child: const Text('Approve', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      )
                    ]
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
