import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import '../services/leave_service.dart';

class ApplyLeavePage extends StatefulWidget {
  final String studentEmail;
  final String studentName;
  final String leaveType; // 'medical' or 'onduty'

  const ApplyLeavePage({
    super.key,
    required this.studentEmail,
    required this.studentName,
    required this.leaveType,
  });

  @override
  State<ApplyLeavePage> createState() => _ApplyLeavePageState();
}

class _ApplyLeavePageState extends State<ApplyLeavePage> {
  final LeaveService _leaveService = LeaveService();
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _proofController = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;
  List<Map<String, dynamic>> _absentRecords = [];
  Set<int> _selectedAbsences = {};
  bool _isLoading = false;
  String? _selectedFileName;

  @override
  void initState() {
    super.initState();
    // Don't load anything initially - wait for date selection
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _proofController.dispose();
    super.dispose();
  }

  Future<void> _selectFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _fromDate = picked;
        if (_toDate != null && _toDate!.isBefore(picked)) {
          _toDate = null;
        }
        _absentRecords = [];
        _selectedAbsences = {};
      });
      await _loadAbsentRecordsForDateRange();
    }
  }

  Future<void> _selectToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate ?? _fromDate ?? DateTime.now(),
      firstDate: _fromDate ?? DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _toDate = picked;
        _absentRecords = [];
        _selectedAbsences = {};
      });
      await _loadAbsentRecordsForDateRange();
    }
  }

  Future<void> _loadAbsentRecordsForDateRange() async {
    if (_fromDate == null) return;

    final effectiveToDate = _toDate ?? _fromDate!;

    setState(() {
      _isLoading = true;
    });

    try {
      final fromStr = DateFormat('yyyy-MM-dd').format(_fromDate!);
      final toStr = DateFormat('yyyy-MM-dd').format(effectiveToDate);
      final records = await _leaveService.getStudentAbsentRecordsForDateRange(
        widget.studentEmail,
        fromStr,
        toStr,
      );

      setState(() {
        _absentRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading absent records: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickPDFFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (files.isNotEmpty) {
        final file = files.first;

        if (!mounted) return;

        setState(() {
          _selectedFileName = file.name;
          _proofController.text = file.name;
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF selected: ${file.name}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking file: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _submitApplication() async {
    if (_selectedAbsences.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one absent class'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a reason'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Get selected absent classes
      final selectedClasses = _selectedAbsences
          .map((index) => _absentRecords[index])
          .toList();

      await _leaveService.applyLeave(
        type: widget.leaveType,
        studentEmail: widget.studentEmail,
        studentName: widget.studentName,
        absentClasses: selectedClasses,
        reason: _reasonController.text.trim(),
        proofUrl: _proofController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${widget.leaveType == "medical" ? "Medical Leave" : "On Duty"} application submitted for ${selectedClasses.length} class(es)!',
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.leaveType == 'medical'
        ? 'Apply Medical Leave'
        : 'Apply On Duty';
    final icon = widget.leaveType == 'medical'
        ? Icons.medical_services
        : Icons.work;

    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: Colors.teal),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(icon, size: 60, color: Colors.teal),
            const SizedBox(height: 10),
            Text(
              _fromDate == null
                  ? 'Select Date Range to View Absences'
                  : 'Select Classes to Apply Leave',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // From Date Selection Card
            Card(
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.calendar_today, color: Colors.teal),
                title: const Text('From Date'),
                subtitle: Text(
                  _fromDate == null
                      ? 'Tap to select start date'
                      : DateFormat('EEEE, MMM dd, yyyy').format(_fromDate!),
                  style: TextStyle(
                    fontWeight: _fromDate != null
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: _fromDate != null ? Colors.teal : Colors.grey,
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: _selectFromDate,
              ),
            ),
            const SizedBox(height: 8),

            // To Date Selection Card
            Card(
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.event, color: Colors.teal),
                title: const Text('To Date'),
                subtitle: Text(
                  _fromDate == null
                      ? 'Select from date first'
                      : _toDate == null
                      ? 'Tap to select end date (optional)'
                      : DateFormat('EEEE, MMM dd, yyyy').format(_toDate!),
                  style: TextStyle(
                    fontWeight: _toDate != null
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: _toDate != null ? Colors.teal : Colors.grey,
                  ),
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: _fromDate != null ? _selectToDate : null,
              ),
            ),
            const SizedBox(height: 20),

            // Show loading or absences list
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_fromDate != null && _absentRecords.isEmpty)
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 60,
                        color: Colors.green.shade700,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Absences Found!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _toDate != null
                            ? 'You were present in all classes from ${DateFormat('MMM dd').format(_fromDate!)} to ${DateFormat('MMM dd, yyyy').format(_toDate!)}'
                            : 'You were present in all classes on ${DateFormat('MMM dd, yyyy').format(_fromDate!)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.green.shade700),
                      ),
                    ],
                  ),
                ),
              )
            else if (_fromDate != null && _absentRecords.isNotEmpty) ...[
              // Info banner
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _toDate != null
                              ? 'Found ${_absentRecords.length} absence(s) from ${DateFormat('MMM dd').format(_fromDate!)} to ${DateFormat('MMM dd, yyyy').format(_toDate!)}'
                              : 'Found ${_absentRecords.length} absence(s) on ${DateFormat('MMM dd, yyyy').format(_fromDate!)}',
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Absent Records List
              Card(
                elevation: 2,
                child: Column(
                  children: List.generate(_absentRecords.length, (index) {
                    final record = _absentRecords[index];
                    final isSelected = _selectedAbsences.contains(index);

                    return CheckboxListTile(
                      value: isSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedAbsences.add(index);
                          } else {
                            _selectedAbsences.remove(index);
                          }
                        });
                      },
                      title: Text(
                        record['subject'] ?? 'Unknown Subject',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(record['date'] ?? ''),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(record['timeSlot'] ?? ''),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.person,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(record['facultyName'] ?? ''),
                            ],
                          ),
                        ],
                      ),
                      secondary: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.cancel, color: Colors.red.shade700),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),

              // Selection Summary
              if (_selectedAbsences.isNotEmpty)
                Card(
                  color: Colors.teal.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.teal.shade700),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${_selectedAbsences.length} class(es) selected. If approved, these absences will be converted to present.',
                            style: TextStyle(
                              color: Colors.teal.shade900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Reason
              TextField(
                controller: _reasonController,
                decoration: InputDecoration(
                  labelText: 'Reason *',
                  hintText: widget.leaveType == 'medical'
                      ? 'e.g., Fever, doctor appointment'
                      : 'e.g., Conference, workshop, official event',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.edit_note),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Proof URL (optional)
              TextField(
                controller: _proofController,
                decoration: InputDecoration(
                  labelText: 'Proof (URL/Description)',
                  hintText: widget.leaveType == 'medical'
                      ? 'Medical certificate details or photo URL'
                      : 'Event details or document URL',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.attach_file),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),

              // PDF Upload Section
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.picture_as_pdf,
                            color: Colors.red.shade700,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Upload PDF Proof',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_selectedFileName != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: Colors.green.shade700,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'PDF Selected:',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      _selectedFileName!,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _selectedFileName = null;
                                    _proofController.clear();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: _pickPDFFile,
                        icon: const Icon(Icons.upload_file),
                        label: Text(
                          _selectedFileName == null
                              ? 'Choose PDF File'
                              : 'Change PDF File',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.teal,
                          padding: const EdgeInsets.all(16),
                          side: BorderSide(color: Colors.teal.shade300),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.leaveType == 'medical'
                            ? '📄 Upload medical certificate (PDF only)'
                            : '📄 Upload event document/letter (PDF only)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              ElevatedButton.icon(
                onPressed: _selectedAbsences.isNotEmpty
                    ? _submitApplication
                    : null,
                icon: const Icon(Icons.send),
                label: Text(
                  'Submit ${widget.leaveType == "medical" ? "Medical Leave" : "On Duty"} Application',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.all(16),
                ),
              ),

              const SizedBox(height: 16),
              Text(
                '* Required fields\n\nNote: Select the specific classes you were absent for. Faculty will review your request and can approve or reject it.',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ] else
              // Initial state - no date selected
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(
                        Icons.calendar_month,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Select a date range above to view your absences',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
