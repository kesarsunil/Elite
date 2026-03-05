import 'package:cloud_firestore/cloud_firestore.dart';

class QueryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Submit an attendance query
  Future<String> submitQuery({
    required String studentEmail,
    required String studentName,
    required String facultyEmail,
    required String facultyName,
    required String queryText,
  }) async {
    try {
      final docRef = await _firestore.collection('queries').add({
        'studentEmail': studentEmail,
        'studentName': studentName,
        'facultyEmail': facultyEmail,
        'facultyName': facultyName,
        'queryText': queryText,
        'status': 'pending', // pending, resolved
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': DateTime.now().toIso8601String(),
      });
      print('✅ Query submitted with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      print('❌ Error submitting query: $e');
      rethrow;
    }
  }

  // Get queries for a specific faculty
  Stream<List<Map<String, dynamic>>> getQueriesForFaculty(String facultyEmail) {
    return _firestore
        .collection('queries')
        .where('facultyEmail', isEqualTo: facultyEmail)
        .snapshots()
        .map((snapshot) {
          final queries = snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList();
          // Sort by createdAt on client side
          queries.sort((a, b) {
            final aTime = a['createdAt'] ?? '';
            final bTime = b['createdAt'] ?? '';
            return bTime.compareTo(aTime);
          });
          return queries;
        });
  }

  // Get queries submitted by a student
  Stream<List<Map<String, dynamic>>> getQueriesByStudent(String studentEmail) {
    return _firestore
        .collection('queries')
        .where('studentEmail', isEqualTo: studentEmail)
        .snapshots()
        .map((snapshot) {
          final queries = snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList();
          // Sort by createdAt on client side
          queries.sort((a, b) {
            final aTime = a['createdAt'] ?? '';
            final bTime = b['createdAt'] ?? '';
            return bTime.compareTo(aTime);
          });
          return queries;
        });
  }

  // Update query status
  Future<void> updateQueryStatus(String queryId, String status) async {
    try {
      await _firestore.collection('queries').doc(queryId).update({
        'status': status,
        'resolvedAt': DateTime.now().toIso8601String(),
      });
      print('✅ Query status updated');
    } catch (e) {
      print('❌ Error updating query status: $e');
      rethrow;
    }
  }

  // Delete a query
  Future<void> deleteQuery(String queryId) async {
    try {
      await _firestore.collection('queries').doc(queryId).delete();
      print('✅ Query deleted');
    } catch (e) {
      print('❌ Error deleting query: $e');
      rethrow;
    }
  }
}
