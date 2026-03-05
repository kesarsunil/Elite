import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Firebase Connection Test Widget
/// Use this to verify Firestore is working correctly
class FirebaseTestWidget extends StatefulWidget {
  const FirebaseTestWidget({super.key});

  @override
  State<FirebaseTestWidget> createState() => _FirebaseTestWidgetState();
}

class _FirebaseTestWidgetState extends State<FirebaseTestWidget> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _status = 'Not tested yet';
  bool _isTesting = false;

  Future<void> _testFirebaseConnection() async {
    setState(() {
      _isTesting = true;
      _status = 'Testing Firebase connection...';
    });

    try {
      // Test 1: Write a test document
      print('🔥 Test 1: Writing test document...');
      await _firestore.collection('_test').doc('test').set({
        'message': 'Hello from Flutter!',
        'timestamp': DateTime.now().toIso8601String(),
      });
      print('✅ Test 1 passed: Document written');

      // Test 2: Read the test document
      print('🔥 Test 2: Reading test document...');
      final doc = await _firestore.collection('_test').doc('test').get();
      print('✅ Test 2 passed: Document read - ${doc.data()}');

      // Test 3: Delete the test document
      print('🔥 Test 3: Deleting test document...');
      await _firestore.collection('_test').doc('test').delete();
      print('✅ Test 3 passed: Document deleted');

      setState(() {
        _status =
            '✅ SUCCESS!\n\n'
            'Firebase Firestore is working correctly!\n\n'
            'All tests passed:\n'
            '✓ Write to Firestore\n'
            '✓ Read from Firestore\n'
            '✓ Delete from Firestore\n\n'
            'You can now add Faculty and Students!';
        _isTesting = false;
      });
    } catch (e) {
      print('❌ Firebase test failed: $e');
      setState(() {
        _status =
            '❌ FAILED!\n\n'
            'Error: $e\n\n'
            'Common issues:\n'
            '1. Firestore Rules - Must allow read/write\n'
            '2. No internet connection\n'
            '3. Firebase not configured properly\n\n'
            'Solution:\n'
            'Open Firebase Console → Firestore → Rules\n'
            'Set: allow read, write: if true;';
        _isTesting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Connection Test'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.wifi_tethering, size: 80, color: Colors.blue),
            const SizedBox(height: 20),
            const Text(
              'Firebase Firestore Connection Test',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'This will verify that your app can connect to Firebase Firestore',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _isTesting ? null : _testFirebaseConnection,
              icon: _isTesting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.play_arrow),
              label: Text(
                _isTesting ? 'Testing...' : 'Test Firebase Connection',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
                textStyle: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _status,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'If test fails, check FIRESTORE_SETUP.md',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
