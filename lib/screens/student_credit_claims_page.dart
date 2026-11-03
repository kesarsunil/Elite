import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';

class StudentCreditClaimsPage extends StatefulWidget {
  final Map<String, dynamic> studentData;

  const StudentCreditClaimsPage({super.key, required this.studentData});

  @override
  State<StudentCreditClaimsPage> createState() => _StudentCreditClaimsPageState();
}

class _StudentCreditClaimsPageState extends State<StudentCreditClaimsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  void _showNewClaimDialog() {
    final eventController = TextEditingController();
    final creditsController = TextEditingController();
    final courseController = TextEditingController();
    final clubController = TextEditingController();
    File? selectedImage;
    String? base64Image;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1A1A1A),
              title: const Text('New Credit Claim', style: TextStyle(color: Colors.white)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: eventController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: 'Event Name', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    TextField(
                      controller: creditsController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: 'Credits', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    TextField(
                      controller: courseController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: 'Course Name', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    TextField(
                      controller: clubController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: 'Club Name', labelStyle: TextStyle(color: Colors.white70)),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50, maxWidth: 1024);
                        if (pickedFile != null) {
                          final bytes = await pickedFile.readAsBytes();
                          setStateDialog(() {
                            selectedImage = File(pickedFile.path);
                            base64Image = base64Encode(bytes);
                          });
                        }
                      },
                      icon: const Icon(Icons.upload_file),
                      label: Text(selectedImage == null ? 'Upload Certificate (Proof)' : 'Certificate Attached'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedImage == null ? Colors.blue : Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (eventController.text.isNotEmpty && creditsController.text.isNotEmpty && base64Image != null) {
                      await _firestore.collection('credit_claims').add({
                        'studentEmail': widget.studentData['email'],
                        'studentName': widget.studentData['name'] ?? 'Student',
                        'eventName': eventController.text.trim(),
                        'credits': creditsController.text.trim(),
                        'courseName': courseController.text.trim(),
                        'clubName': clubController.text.trim(),
                        'proofImage': base64Image,
                        'status': 'Pending',
                        'timestamp': FieldValue.serverTimestamp(),
                      });
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C3AED)),
                  child: const Text('Submit Claim', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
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
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        title: const Text('Credit Claims'),
        backgroundColor: const Color(0xFF0A0A0A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showNewClaimDialog,
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('credit_claims')
            .where('studentEmail', isEqualTo: widget.studentData['email'])
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final claims = snapshot.data?.docs ?? [];
          if (claims.isEmpty) {
            return const Center(
              child: Text('You have not submitted any credit claims yet.', style: TextStyle(color: Colors.white54)),
            );
          }

          // Sort manually because compound queries require an index in firestore if we use orderBy with where
          claims.sort((a, b) {
            final aTime = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            final bTime = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });

          return ListView.builder(
            itemCount: claims.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final claim = claims[index].data() as Map<String, dynamic>;
              final status = claim['status'] ?? 'Pending';
              
              return Card(
                color: const Color(0xFF1A1A1A),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: status == 'Pending' ? Colors.orange : (status == 'Approved' ? Colors.green : Colors.red),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(claim['eventName'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: status == 'Pending' ? Colors.orange.withOpacity(0.2) : (status == 'Approved' ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              status,
                              style: TextStyle(
                                color: status == 'Pending' ? Colors.orange : (status == 'Approved' ? Colors.green : Colors.red),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Credits: ${claim['credits']}', style: const TextStyle(color: Colors.white70)),
                      Text('Course: ${claim['courseName']}', style: const TextStyle(color: Colors.white70)),
                      Text('Club: ${claim['clubName']}', style: const TextStyle(color: Colors.white70)),
                      
                      if (status == 'Rejected' && claim['rejectionReason'] != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                          child: Text('Reason: ${claim['rejectionReason']}', style: const TextStyle(color: Colors.redAccent)),
                        ),
                      ],
                      
                      if (claim['proofImage'] != null) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => _showImageDialog(context, claim['proofImage']),
                          icon: const Icon(Icons.image, color: Colors.blue),
                          label: const Text('View Proof', style: TextStyle(color: Colors.blue)),
                        ),
                      ]
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showNewClaimDialog,
        backgroundColor: const Color(0xFF7C3AED),
        child: const Icon(Icons.add),
      ),
    );
  }
}
