import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // HOD credentials
  static const String hodEmail = '99230041026@gmail.com';
  static const String hodPassword = '123456';

  // Login HOD
  Future<bool> loginHOD(String email, String password) async {
    return email == hodEmail && password == hodPassword;
  }

  // Login Faculty
  Future<Map<String, dynamic>?> loginFaculty(
    String email,
    String password,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('faculty')
          .where('email', isEqualTo: email)
          .where('password', isEqualTo: password)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first.data();
      }
      return null;
    } catch (e) {
      print('Error logging in faculty: $e');
      return null;
    }
  }

  // Login Student
  Future<Map<String, dynamic>?> loginStudent(
    String email,
    String password,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('students')
          .where('email', isEqualTo: email)
          .where('password', isEqualTo: password)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first.data();
      }
      return null;
    } catch (e) {
      print('Error logging in student: $e');
      return null;
    }
  }

  // Add Faculty
  Future<void> addFaculty(String name, String email, String password) async {
    try {
      print('📝 Adding faculty to Firestore: $name ($email)');
      await _firestore.collection('faculty').add({
        'name': name,
        'email': email,
        'password': password,
        'createdAt': DateTime.now().toIso8601String(),
      });
      print('✅ Faculty added successfully to Firestore!');
    } catch (e) {
      print('❌ Error adding faculty to Firestore: $e');
      rethrow;
    }
  }

  // Add Student
  Future<void> addStudent(
    String name,
    String email,
    String password,
    String mobile,
  ) async {
    try {
      print('[DEBUG] Adding student to Firestore: $name ($email)');
      await _firestore.collection('students').add({
        'name': name,
        'email': email,
        'password': password,
        'mobile': mobile,
        'createdAt': DateTime.now().toIso8601String(),
      });
      print('[DEBUG] Student added successfully to Firestore!');
    } catch (e) {
      print('[ERROR] Error adding student to Firestore: $e');
      rethrow;
    }
  }

  // Get all Faculty
  Stream<List<Map<String, dynamic>>> getAllFaculty() {
    return _firestore
        .collection('faculty')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get all Students
  Stream<List<Map<String, dynamic>>> getAllStudents() {
    return _firestore
        .collection('students')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Delete Faculty
  Future<void> deleteFaculty(String id) async {
    try {
      await _firestore.collection('faculty').doc(id).delete();
    } catch (e) {
      print('Error deleting faculty: $e');
      rethrow;
    }
  }

  // Delete Student
  Future<void> deleteStudent(String id) async {
    try {
      await _firestore.collection('students').doc(id).delete();
    } catch (e) {
      print('Error deleting student: $e');
      rethrow;
    }
  }
}
