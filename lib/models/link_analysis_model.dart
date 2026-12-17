import 'package:cloud_firestore/cloud_firestore.dart';

class LinkAnalysisModel {
  final String id;
  final String userUid;
  final String rawUrl;
  final String domain;
  final int riskScore;
  final String verdict; // safe, suspicious, phishing
  final String inputSource;
  final int scannedAt;

  LinkAnalysisModel({
    required this.id,
    required this.userUid,
    required this.rawUrl,
    required this.domain,
    required this.riskScore,
    required this.verdict,
    required this.inputSource,
    required this.scannedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userUid': userUid,
      'rawUrl': rawUrl,
      'domain': domain,
      'riskScore': riskScore,
      'verdict': verdict,
      'inputSource': inputSource,
      'scannedAt': scannedAt,
    };
  }

  factory LinkAnalysisModel.fromMap(Map<String, dynamic> map, String docId) {
    return LinkAnalysisModel(
      id: map['id'] ?? docId,
      userUid: map['userUid'] ?? '',
      rawUrl: map['rawUrl'] ?? '',
      domain: map['domain'] ?? '',
      riskScore: map['riskScore'] ?? 50,
      verdict: map['verdict'] ?? 'suspicious',
      inputSource: map['inputSource'] ?? 'manual',
      scannedAt: map['scannedAt'] is Timestamp
          ? (map['scannedAt'] as Timestamp).millisecondsSinceEpoch
          : (map['scannedAt'] ?? DateTime.now().millisecondsSinceEpoch),
    );
  }
}
