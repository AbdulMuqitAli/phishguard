import 'package:cloud_firestore/cloud_firestore.dart';

class StudentModel {
  final String uid;
  final String fullName;
  final String email;
  final DateTime? createdAt;

  StudentModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory StudentModel.fromMap(Map<String, dynamic> map, String docId) {
    final ts = map['createdAt'];
    return StudentModel(
      uid: map['uid'] ?? docId,
      fullName: map['fullName'] ?? '',
      email: map['email'] ?? '',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}