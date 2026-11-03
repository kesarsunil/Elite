import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart'; // Import navigatorKey

class AiAssistantFab extends StatelessWidget {
  const AiAssistantFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'ai_assistant_fab_${UniqueKey().toString()}',
      onPressed: () {
        showModalBottomSheet(
          context: navigatorKey.currentContext ?? context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => const AIAssistantBot(),
        );
      },
      backgroundColor: const Color(0xFFD97706),
      child: const Icon(Icons.smart_toy, color: Colors.white),
    );
  }
}

class AIAssistantBot extends StatefulWidget {
  const AIAssistantBot({super.key});

  @override
  State<AIAssistantBot> createState() => _AIAssistantBotState();
}

class _AIAssistantBotState extends State<AIAssistantBot> {
  bool _isLoading = true;
  List<String> _absentStudents = [];
  List<Map<String, dynamic>> _highRisk = [];
  List<Map<String, dynamic>> _mediumRisk = [];
  List<Map<String, dynamic>> _lowRisk = [];

  @override
  void initState() {
    super.initState();
    _analyzeData();
  }

  Future<void> _analyzeData() async {
    final firestore = FirebaseFirestore.instance;
    
    // 1. Analyze Absents (< 75% attendance)
    final attendanceDocs = await firestore.collection('attendance').get();
    Map<String, Map<String, dynamic>> studentStats = {};
    for (var doc in attendanceDocs.docs) {
      final students = List<Map<String, dynamic>>.from(doc['students'] ?? []);
      for (var s in students) {
        final email = s['email'];
        final name = s['name'] ?? email;
        final isPresent = s['present'] == true;
        
        if (!studentStats.containsKey(email)) {
          studentStats[email] = {'name': name, 'total': 0, 'present': 0};
        }
        studentStats[email]!['total'] = studentStats[email]!['total'] + 1;
        if (isPresent) {
          studentStats[email]!['present'] = studentStats[email]!['present'] + 1;
        }
      }
    }

    _absentStudents = studentStats.entries.where((e) {
      final total = e.value['total'] as int;
      final present = e.value['present'] as int;
      return total > 0 && (present / total) < 0.75;
    }).map((e) => e.value['name'] as String).toList();

    // 2. Analyze Complaints (Risk Levels)
    final complaintsDocs = await firestore.collection('student_affairs_complaints').get();
    for (var doc in complaintsDocs.docs) {
      final data = doc.data();
      final category = data['category'] ?? '';
      
      if (category == 'SOS EMERGENCY' || category == 'Substance Abuse' || category == 'Ragging') {
        _highRisk.add(data);
      } else if (category == 'Theft') {
        _mediumRisk.add(data);
      } else {
        _lowRisk.add(data);
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildRiskSection(String title, List<Map<String, dynamic>> items, Color color, IconData icon) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        const SizedBox(height: 8),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(left: 28.0, bottom: 4.0),
          child: Text('• ${item['studentName']} - ${item['category']}', style: const TextStyle(color: Colors.white70)),
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.smart_toy, color: Color(0xFFD97706), size: 28),
              const SizedBox(width: 12),
              const Text('AI Assistant', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white54),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(color: Colors.white24),
          Expanded(
            child: _isLoading 
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Color(0xFFD97706)),
                      SizedBox(height: 16),
                      Text('Analyzing attendance & complaints...', style: TextStyle(color: Colors.white54)),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Here is my analysis of the current situation:',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      const SizedBox(height: 20),
                      
                      // Long Absents
                      const Row(
                        children: [
                          Icon(Icons.person_off, color: Colors.orange, size: 20),
                          SizedBox(width: 8),
                          Text('Long Absents (High Risk)', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_absentStudents.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(left: 28.0),
                          child: Text('No students currently have long absents.', style: TextStyle(color: Colors.white70)),
                        )
                      else
                        ..._absentStudents.map((name) => Padding(
                          padding: const EdgeInsets.only(left: 28.0, bottom: 4.0),
                          child: Text('• $name', style: const TextStyle(color: Colors.white70)),
                        )),
                      
                      const SizedBox(height: 20),
                      const Divider(color: Colors.white12),
                      
                      // Risk Levels
                      _buildRiskSection('High Risk Requests', _highRisk, Colors.redAccent, Icons.error),
                      _buildRiskSection('Medium Risk Requests', _mediumRisk, Colors.amber, Icons.warning),
                      _buildRiskSection('Low Risk Requests', _lowRisk, Colors.green, Icons.info),
                    ],
                  ),
                ),
          ),
        ],
      ),
    );
  }
}
