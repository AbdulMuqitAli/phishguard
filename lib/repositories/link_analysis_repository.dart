import '../models/link_analysis_model.dart';
import '../services/firestore_service.dart';
import '../database/database_schema.dart';

class LinkAnalysisRepository {
  static Future<void> saveAnalysis(String userUid, LinkAnalysisModel analysis) async {
    // Save to Firestore
    await FirestoreService.saveScan(userUid, analysis);
  }

  static Stream<List<LinkAnalysisModel>> getScansStream(String userUid) {
    return FirestoreService.streamScans(userUid);
  }

  static Future<void> deleteAnalysis(String userUid, String scanId) async {
    await FirestoreService.deleteScan(userUid, scanId);
    final db = await DatabaseSchema.getDatabase();
    await db.delete('scanned_urls', where: 'id = ?', whereArgs: [scanId]);
  }

  static Future<void> deleteAllAnalyses(String userUid) async {
    await FirestoreService.deleteAllScans(userUid);
    final db = await DatabaseSchema.getDatabase();
    await db.delete('scanned_urls');
  }
}
