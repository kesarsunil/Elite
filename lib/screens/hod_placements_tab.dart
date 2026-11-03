import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HODPlacementsTab extends StatefulWidget {
  const HODPlacementsTab({super.key});

  @override
  State<HODPlacementsTab> createState() => _HODPlacementsTabState();
}

class _HODPlacementsTabState extends State<HODPlacementsTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void _showAddJobDialog() {
    final titleController = TextEditingController();
    final companyController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Add Job Posting', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Job Title', labelStyle: TextStyle(color: Colors.white70)),
                ),
                TextField(
                  controller: companyController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: 'Company Name', labelStyle: TextStyle(color: Colors.white70)),
                ),
                TextField(
                  controller: descController,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description', labelStyle: TextStyle(color: Colors.white70)),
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
                if (titleController.text.isNotEmpty && companyController.text.isNotEmpty) {
                  await _firestore.collection('jobs').add({
                    'title': titleController.text.trim(),
                    'company': companyController.text.trim(),
                    'description': descController.text.trim(),
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  
                  // Notify all students
                  final studentsSnapshot = await _firestore.collection('users').where('role', isEqualTo: 'student').get();
                  final batch = _firestore.batch();
                  for (var student in studentsSnapshot.docs) {
                    final email = student['email'];
                    final notificationRef = _firestore.collection('pendingNotifications').doc();
                    batch.set(notificationRef, {
                      'studentEmail': email,
                      'title': 'New Job Posting',
                      'body': '${titleController.text.trim()} at ${companyController.text.trim()}',
                      'status': 'pending',
                      'type': 'job',
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                  }
                  await batch.commit();

                  if (context.mounted) Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C3AED)),
              child: const Text('Add Job', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: _showAddJobDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Job'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('jobs').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              final jobs = snapshot.data?.docs ?? [];
              if (jobs.isEmpty) {
                return const Center(child: Text('No jobs posted yet.', style: TextStyle(color: Colors.white54)));
              }

              return ListView.builder(
                itemCount: jobs.length,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemBuilder: (context, index) {
                  final job = jobs[index].data() as Map<String, dynamic>;
                  return Card(
                    color: const Color(0xFF1A1A1A),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(job['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text(job['company'] ?? '', style: const TextStyle(color: Colors.white70)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _firestore.collection('jobs').doc(jobs[index].id).delete(),
                      ),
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
}
