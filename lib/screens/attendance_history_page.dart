import 'package:flutter/material.dart';
import '../services/attendance_service.dart';

class AttendanceHistoryPage extends StatelessWidget {
  final Map<String, dynamic> facultyData;

  const AttendanceHistoryPage({super.key, required this.facultyData});

  @override
  Widget build(BuildContext context) {
    final AttendanceService attendanceService = AttendanceService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance History'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: attendanceService.getAttendanceByFaculty(facultyData['email']),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final attendanceList = snapshot.data ?? [];

          if (attendanceList.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No attendance records yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: attendanceList.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final attendance = attendanceList[index];
              final students = List<Map<String, dynamic>>.from(
                attendance['students'] ?? [],
              );
              final presentCount = students
                  .where((s) => s['present'] == true)
                  .length;
              final totalCount = students.length;
              final date = DateTime.parse(attendance['date']);
              final canEdit = attendanceService.canEditAttendance(
                attendance['date'],
              );

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 4,
                child: InkWell(
                  onTap: () {
                    _showAttendanceDetails(
                      context,
                      attendance,
                      canEdit,
                      attendanceService,
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.book,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Attendance',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  if (attendance['timeSlot'] != null)
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time,
                                          size: 14,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          attendance['timeSlot'],
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.green,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                            if (canEdit)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Editable',
                                  style: TextStyle(
                                    color: Colors.orange,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _buildStatChip(
                              'Present',
                              presentCount.toString(),
                              Colors.green,
                            ),
                            const SizedBox(width: 8),
                            _buildStatChip(
                              'Absent',
                              (totalCount - presentCount).toString(),
                              Colors.red,
                            ),
                            const SizedBox(width: 8),
                            _buildStatChip(
                              'Total',
                              totalCount.toString(),
                              Colors.blue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  void _showAttendanceDetails(
    BuildContext context,
    Map<String, dynamic> attendance,
    bool canEdit,
    AttendanceService attendanceService,
  ) {
    final students = List<Map<String, dynamic>>.from(
      attendance['students'] ?? [],
    );
    final date = DateTime.parse(attendance['date']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Attendance Record',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if (canEdit)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            '✏️ You can edit this attendance (within 24 hours)',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: students.length,
                    padding: const EdgeInsets.all(16),
                    itemBuilder: (context, index) {
                      final student = students[index];
                      final isPresent = student['present'] ?? false;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isPresent
                                ? Colors.green
                                : Colors.red.shade300,
                            child: Icon(
                              isPresent ? Icons.check : Icons.close,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(student['name'] ?? 'Unknown'),
                          subtitle: Text(student['email'] ?? ''),
                          trailing: Chip(
                            label: Text(
                              isPresent ? 'Present' : 'Absent',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            backgroundColor: isPresent
                                ? Colors.green
                                : Colors.red,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (canEdit)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _editAttendance(context, attendance, attendanceService);
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit Attendance'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  void _editAttendance(
    BuildContext context,
    Map<String, dynamic> attendance,
    AttendanceService attendanceService,
  ) {
    final students = List<Map<String, dynamic>>.from(
      attendance['students'] ?? [],
    );
    Map<String, bool> editedAttendance = {};

    for (var student in students) {
      editedAttendance[student['email']] = student['present'] ?? false;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Attendance'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: students.length,
                itemBuilder: (context, index) {
                  final student = students[index];
                  final email = student['email'];

                  return CheckboxListTile(
                    title: Text(student['name'] ?? 'Unknown'),
                    subtitle: Text(email),
                    value: editedAttendance[email],
                    onChanged: (value) {
                      setState(() {
                        editedAttendance[email] = value ?? false;
                      });
                    },
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    List<Map<String, dynamic>> updatedStudents = [];
                    for (var student in students) {
                      updatedStudents.add({
                        'email': student['email'],
                        'name': student['name'],
                        'present': editedAttendance[student['email']] ?? false,
                      });
                    }

                    await attendanceService.updateAttendance(
                      attendance['id'],
                      updatedStudents,
                    );

                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ Attendance updated successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}
