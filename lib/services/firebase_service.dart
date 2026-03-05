import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  // Get Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Example: Add data to a collection
  Future<void> addData(String collection, Map<String, dynamic> data) async {
    try {
      await _firestore.collection(collection).add(data);
      print('Data added successfully');
    } catch (e) {
      print('Error adding data: $e');
      rethrow;
    }
  }

  // Example: Get all documents from a collection
  Future<List<Map<String, dynamic>>> getData(String collection) async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection(collection)
          .get();
      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('Error getting data: $e');
      rethrow;
    }
  }

  // Example: Get a specific document by ID
  Future<Map<String, dynamic>?> getDocumentById(
    String collection,
    String docId,
  ) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection(collection)
          .doc(docId)
          .get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>?;
      }
      return null;
    } catch (e) {
      print('Error getting document: $e');
      rethrow;
    }
  }

  // Example: Update a document
  Future<void> updateData(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _firestore.collection(collection).doc(docId).update(data);
      print('Data updated successfully');
    } catch (e) {
      print('Error updating data: $e');
      rethrow;
    }
  }

  // Example: Delete a document
  Future<void> deleteData(String collection, String docId) async {
    try {
      await _firestore.collection(collection).doc(docId).delete();
      print('Data deleted successfully');
    } catch (e) {
      print('Error deleting data: $e');
      rethrow;
    }
  }

  // Example: Stream data from a collection (real-time updates)
  Stream<List<Map<String, dynamic>>> streamData(String collection) {
    return _firestore
        .collection(collection)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  // Example: Query data with conditions
  Future<List<Map<String, dynamic>>> queryData(
    String collection,
    String field,
    dynamic value,
  ) async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection(collection)
          .where(field, isEqualTo: value)
          .get();
      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('Error querying data: $e');
      rethrow;
    }
  }
}
