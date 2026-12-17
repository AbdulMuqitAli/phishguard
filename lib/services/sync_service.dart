import 'package:cloud_firestore/cloud_firestore.dart';
import '../database/database_schema.dart';

class SyncService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> processSyncQueue(String userUid) async {
    if (userUid.isEmpty) return;

    try {
      final db = await DatabaseSchema.getDatabase();
      final queueItems = await db.query('sync_queue', limit: 50);

      for (var item in queueItems) {
        final id = item['id'] as int;
        final entityType = item['entity_type'] as String;
        final entityId = item['entity_id'] as String;

        bool success = false;

        if (entityType == 'scan') {
          success = await _syncScanToFirestore(userUid, entityId);
        } else if (entityType == 'domain_rule') {
          success = await _syncDomainRuleToFirestore(userUid, entityId);
        } else if (entityType == 'threat_report') {
          success = await _syncThreatReportToFirestore(userUid, entityId);
        }

        if (success) {
          await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
        }
      }
    } catch (e) {
      print('Sync queue processing error: $e');
    }
  }

  static Future<bool> _syncScanToFirestore(String userUid, String scanId) async {
    try {
      final details = await DatabaseSchema.getScanDetails(scanId);
      if (details == null) return true; // nothing to sync

      final scanMap = details['scan'] as Map<String, dynamic>;
      await _firestore
          .collection('users')
          .doc(userUid)
          .collection('scans')
          .doc(scanId)
          .set({
        'rawUrl': scanMap['raw_url'],
        'normalizedUrl': scanMap['normalized_url'],
        'domain': scanMap['domain'],
        'inputSource': scanMap['input_source'],
        'riskScore': scanMap['risk_score'],
        'verdict': scanMap['verdict'],
        'scannedAt': FieldValue.serverTimestamp(),
        'syncedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Mark local as synced
      final db = await DatabaseSchema.getDatabase();
      await db.update(
        'scanned_urls',
        {'sync_status': 'synced', 'synced_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [scanId],
      );

      return true;
    } catch (e) {
      print('Failed to sync scan $scanId: $e');
      return false;
    }
  }

  static Future<bool> _syncDomainRuleToFirestore(String userUid, String domain) async {
    try {
      await _firestore
          .collection('users')
          .doc(userUid)
          .collection('domain_rules')
          .doc(domain.replaceAll('.', '_'))
          .set({
        'domain': domain,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      print('Failed to sync domain rule: $e');
      return false;
    }
  }

  static Future<bool> _syncThreatReportToFirestore(String userUid, String url) async {
    try {
      await _firestore.collection('threat_reports').add({
        'reporterUid': userUid,
        'url': url,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Failed to sync threat report: $e');
      return false;
    }
  }
}
