import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/student_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> registerStudent({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;
    await user.updateDisplayName(fullName.trim());

    final student = StudentModel(
      uid: user.uid,
      fullName: fullName.trim(),
      email: email.trim(),
      createdAt: DateTime.now(),
    );

    await _firestore
        .collection('students')
        .doc(user.uid)
        .set(student.toMap());

    // Required: send verification email after registration
    await user.sendEmailVerification();

    return credential;
  }

  Future<UserCredential> loginStudent({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<StudentModel?> fetchStudentProfile(String uid) async {
    final doc = await _firestore.collection('students').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return StudentModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}