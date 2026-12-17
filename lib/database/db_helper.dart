import '../services/threat_intelligence_engine.dart';
import '../services/notification_service.dart';
import '../models/security_models.dart';
import 'database_schema.dart';
import '../helpers/link_helpers.dart';

class DBHelper {
  static Future<void> deleteHistory() async {
    final db = await DatabaseSchema.getDatabase();
    await db.delete('links');
    await db.delete('scanned_urls');
    await NotificationService.triggerEventNotification(NotificationEvents.historyDeleted);
  }

  static Future<void> deleteReports() async {
    final db = await DatabaseSchema.getDatabase();
    await db.delete('batches');
    await db.delete('threat_reports');
  }

  static Future<Map<String, dynamic>> addLink(String url) async {
    try {
      final result = await ThreatIntelligenceEngine.analyzeUrl(
        rawUrl: url,
        userUid: 'local_user',
        inputSource: 'manual',
      );
      final scan = result['scan'] as ScanRecord;
      final signals = (result['signals'] as List<RiskSignalModel>);
      final linkData = {
        'url': scan.rawUrl,
        'score': scan.riskScore,
        'details': signals.map((e) => '${e.triggered == 1 ? "🚨" : "✅"} ${e.signalLabel}: ${e.detail}').join('\n'),
        'date': nowString(),
        'inUpdate': 0,
      };
      final db = await DatabaseSchema.getDatabase();
      int id = await db.insert('links', linkData);
      return {
        'id': id,
        ...linkData,
      };
    } catch (_) {
      final db = await DatabaseSchema.getDatabase();
      Map<String, dynamic> link = {
        'url': url,
        'score': getScore(url),
        'details': getDetails(url),
        'date': nowString(),
        'inUpdate': 0,
      };
      int id = await db.insert('links', link);
      link['id'] = id;
      return link;
    }
  }

  static Future<List<Map<String, dynamic>>> getLinks() async {
    final db = await DatabaseSchema.getDatabase();
    return db.query('links', orderBy: 'id DESC');
  }

  static Future<List<Map<String, dynamic>>> getUpdateLinks() async {
    final db = await DatabaseSchema.getDatabase();
    return db.query('links', where: 'inUpdate = 1', orderBy: 'id DESC');
  }

  static Future<void> addToUpdate(int id) async {
    final db = await DatabaseSchema.getDatabase();
    await db.update('links', {'inUpdate': 1}, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> addToUpdateByUrl(String url, {int? score, String? details}) async {
    final db = await DatabaseSchema.getDatabase();
    final existing = await db.query('links', where: 'url = ?', whereArgs: [url]);
    if (existing.isNotEmpty) {
      await db.update('links', {'inUpdate': 1}, where: 'url = ?', whereArgs: [url]);
    } else {
      await db.insert('links', {
        'url': url,
        'score': score ?? getScore(url),
        'details': details ?? getDetails(url),
        'date': nowString(),
        'inUpdate': 1,
      });
    }
  }

  static Future<void> removeFromUpdate(dynamic idOrUrl) async {
    final db = await DatabaseSchema.getDatabase();
    if (idOrUrl is int) {
      await db.update('links', {'inUpdate': 0}, where: 'id = ?', whereArgs: [idOrUrl]);
    } else if (idOrUrl is String) {
      if (int.tryParse(idOrUrl) != null) {
        await db.update('links', {'inUpdate': 0}, where: 'id = ?', whereArgs: [int.parse(idOrUrl)]);
      } else {
        await db.update('links', {'inUpdate': 0}, where: 'url = ?', whereArgs: [idOrUrl]);
      }
    }
  }

  static Future<int> reanalyzeUpdateQueue() async {
    final queued = await getUpdateLinks();
    if (queued.isEmpty) return 0;

    int reanalyzedCount = 0;
    final db = await DatabaseSchema.getDatabase();

    for (var link in queued) {
      final String url = link['url'];
      final dynamic id = link['id'];
      try {
        final result = await ThreatIntelligenceEngine.analyzeUrl(
          rawUrl: url,
          userUid: 'local_user',
          inputSource: 'scheduled_update',
        );
        final scan = result['scan'] as ScanRecord;
        final signals = (result['signals'] as List<RiskSignalModel>);
        final newDetails = signals.map((e) => '${e.triggered == 1 ? "🚨" : "✅"} ${e.signalLabel}: ${e.detail}').join('\n');

        await db.update(
          'links',
          {
            'score': scan.riskScore,
            'details': newDetails,
            'date': nowString(),
            'inUpdate': 1,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
        reanalyzedCount++;
      } catch (_) {
        // Fallback
      }
    }

    if (reanalyzedCount > 0) {
      await NotificationService.showLocalNotification(
        title: '🔄 Batch Security Update Complete',
        body: '$reanalyzedCount links re-analyzed in your scheduled updates queue.',
        payload: 'update_queue',
      );
    }

    return reanalyzedCount;
  }

  static Future<Map<String, dynamic>> addBatch(List<String> urls) async {
    final db = await DatabaseSchema.getDatabase();
    Map<String, dynamic> batch = {
      'urls': urls.join('\n'),
      'date': nowString(),
    };
    int id = await db.insert('batches', batch);
    batch['id'] = id;
    return batch;
  }

  static Future<List<Map<String, dynamic>>> getBatches() async {
    final db = await DatabaseSchema.getDatabase();
    return db.query('batches', orderBy: 'id DESC');
  }
}
