import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/link_analysis_model.dart';
import '../models/security_models.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> initializeCollections(String userUid) async {
    if (userUid.isEmpty) return;
    try {
      await _firestore.collection('students').doc(userUid).set({
        'uid': userUid,
        'initializedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('scans').doc('init_scan').set({
        'id': 'init_scan',
        'userUid': userUid,
        'rawUrl': 'https://example.com',
        'verdict': 'safe',
        'riskScore': 90,
        'initializedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('domain_rules').doc('init_rule').set({
        'domain': 'trusted-domain.com',
        'ruleType': 'whitelist',
        'userUid': userUid,
        'initializedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('threat_reports').doc('init_report').set({
        'url': 'https://phish-test.com',
        'category': 'Credential Harvesting',
        'userUid': userUid,
        'initializedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection('notifications').doc('init_notification').set({
        'title': 'Security System Initialized',
        'body': 'PhishGuard threat protection active.',
        'userUid': userUid,
        'initializedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('FirestoreService initializeCollections error: $e');
    }
  }

  static Future<void> saveScanDirect(ScanRecord scan) async {
    if (scan.userUid.isEmpty) return;
    try {
      await _firestore.collection('scans').doc(scan.id).set({
        'id': scan.id,
        'userUid': scan.userUid,
        'rawUrl': scan.rawUrl,
        'domain': scan.domain,
        'riskScore': scan.riskScore,
        'verdict': scan.verdict,
        'scannedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('FirestoreService saveScanDirect error: $e');
    }
  }

  static Future<void> saveDomainRuleDirect(DomainRuleModel rule) async {
    if (rule.userUid.isEmpty) return;
    try {
      await _firestore.collection('domain_rules').doc(rule.domain.replaceAll('.', '_')).set({
        'userUid': rule.userUid,
        'domain': rule.domain,
        'ruleType': rule.ruleType,
        'reason': rule.reason,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('FirestoreService saveDomainRuleDirect error: $e');
    }
  }

  static Future<void> saveThreatReportDirect(ThreatReportModel report) async {
    if (report.userUid.isEmpty) return;
    try {
      await _firestore.collection('threat_reports').add({
        'userUid': report.userUid,
        'url': report.url,
        'domain': report.domain,
        'category': report.category,
        'notes': report.notes,
        'moderationStatus': report.moderationStatus,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('FirestoreService saveThreatReportDirect error: $e');
    }
  }

  static Future<void> saveNotificationDirect(String title, String body, String type) async {
    try {
      await _firestore.collection('notifications').add({
        'title': title,
        'body': body,
        'type': type,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('FirestoreService saveNotificationDirect error: $e');
    }
  }

  static Future<void> saveScan(String userUid, LinkAnalysisModel scan) async {
    if (userUid.isEmpty) return;
    try {
      await _firestore
          .collection('users')
          .doc(userUid)
          .collection('scans')
          .doc(scan.id)
          .set(scan.toMap(), SetOptions(merge: true));
    } catch (e) {
      print('FirestoreService saveScan error: $e');
    }
  }

  static Stream<List<LinkAnalysisModel>> streamScans(String userUid) {
    if (userUid.isEmpty) {
      return Stream.value([]);
    }
    return _firestore
        .collection('users')
        .doc(userUid)
        .collection('scans')
        .orderBy('scannedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LinkAnalysisModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  static Future<void> deleteScan(String userUid, String scanId) async {
    if (userUid.isEmpty) return;
    try {
      await _firestore
          .collection('users')
          .doc(userUid)
          .collection('scans')
          .doc(scanId)
          .delete();
      await _firestore.collection('scans').doc(scanId).delete();
    } catch (e) {
      print('FirestoreService deleteScan error: $e');
    }
  }

  static Future<void> deleteAllScans(String userUid) async {
    if (userUid.isEmpty) return;
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userUid)
          .collection('scans')
          .get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      print('FirestoreService deleteAllScans error: $e');
    }
  }
}
