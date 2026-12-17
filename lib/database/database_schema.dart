import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' show join;
import '../models/security_models.dart';
import '../helpers/link_helpers.dart';
import '../services/firestore_service.dart';

class DatabaseSchema {
  static Database? _db;

  static Future<Database> getDatabase() async {
    if (_db != null) return _db!;

    String path = join(
      await getDatabasesPath(),
      'link_analyzer.db',
    );

    _db = await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await _createTables(db);
        }
      },
    );

    return _db!;
  }

  static Future<void> _createTables(Database db) async {
    // Legacy tables for backward compatibility
    await db.execute(
      'CREATE TABLE IF NOT EXISTS links(id INTEGER PRIMARY KEY AUTOINCREMENT, url TEXT, score INTEGER, details TEXT, date TEXT, inUpdate INTEGER)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS batches(id INTEGER PRIMARY KEY AUTOINCREMENT, urls TEXT, date TEXT)',
    );

    // 1. users_profile
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users_profile (
        id TEXT PRIMARY KEY,
        firebase_uid TEXT UNIQUE,
        full_name TEXT,
        email TEXT,
        role TEXT,
        biometric_enabled INTEGER,
        updated_at INTEGER
      )
    ''');

    // 2. scanned_urls
    await db.execute('''
      CREATE TABLE IF NOT EXISTS scanned_urls (
        id TEXT PRIMARY KEY,
        user_uid TEXT,
        raw_url TEXT,
        normalized_url TEXT,
        domain TEXT,
        input_source TEXT,
        risk_score INTEGER,
        verdict TEXT,
        is_offline_fallback INTEGER,
        sync_status TEXT,
        scanned_at INTEGER,
        synced_at INTEGER,
        FOREIGN KEY (user_uid) REFERENCES users_profile (firebase_uid) ON DELETE CASCADE
      )
    ''');

    // 3. scan_risk_signals
    await db.execute('''
      CREATE TABLE IF NOT EXISTS scan_risk_signals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_id TEXT,
        signal_code TEXT,
        signal_label TEXT,
        weight INTEGER,
        triggered INTEGER,
        detail TEXT,
        FOREIGN KEY (scan_id) REFERENCES scanned_urls (id) ON DELETE CASCADE
      )
    ''');

    // 4. redirect_hops
    await db.execute('''
      CREATE TABLE IF NOT EXISTS redirect_hops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_id TEXT,
        hop_order INTEGER,
        hop_url TEXT,
        domain TEXT,
        status_code INTEGER,
        is_final INTEGER,
        FOREIGN KEY (scan_id) REFERENCES scanned_urls (id) ON DELETE CASCADE
      )
    ''');

    // 5. link_metadata
    await db.execute('''
      CREATE TABLE IF NOT EXISTS link_metadata (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_id TEXT,
        scheme TEXT,
        has_https INTEGER,
        page_title TEXT,
        subdomain_count INTEGER,
        has_ip_host INTEGER,
        is_punycode INTEGER,
        domain_age_days INTEGER,
        FOREIGN KEY (scan_id) REFERENCES scanned_urls (id) ON DELETE CASCADE
      )
    ''');

    // 6. domain_rules
    await db.execute('''
      CREATE TABLE IF NOT EXISTS domain_rules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_uid TEXT,
        domain TEXT,
        rule_type TEXT,
        reason TEXT,
        sync_status TEXT,
        created_at INTEGER
      )
    ''');

    // 7. threat_reports
    await db.execute('''
      CREATE TABLE IF NOT EXISTS threat_reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_uid TEXT,
        url TEXT,
        domain TEXT,
        category TEXT,
        notes TEXT,
        moderation_status TEXT,
        sync_status TEXT,
        created_at INTEGER
      )
    ''');

    // 8. sync_queue
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT,
        entity_id TEXT,
        operation TEXT,
        retry_count INTEGER,
        last_error TEXT,
        updated_at INTEGER
      )
    ''');

    // 11. notifications
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_uid TEXT,
        title TEXT,
        body TEXT,
        type TEXT,
        time TEXT,
        timestamp INTEGER,
        is_read INTEGER
      )
    ''');
  }

  static Future<void> ensureUserProfileExists(String userUid) async {
    if (userUid.isEmpty) return;
    try {
      final db = await getDatabase();
      final maps = await db.query('users_profile', where: 'firebase_uid = ?', whereArgs: [userUid]);
      if (maps.isEmpty) {
        await db.insert('users_profile', {
          'id': 'profile_${DateTime.now().millisecondsSinceEpoch}',
          'firebase_uid': userUid,
          'full_name': 'Student User',
          'email': 'student@domain.com',
          'role': 'student',
          'biometric_enabled': 0,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    } catch (_) {}
  }

  static Future<void> saveCompleteScan({
    required ScanRecord scan,
    required List<RiskSignalModel> signals,
    required List<RedirectHopModel> hops,
    required LinkMetadataModel metadata,
  }) async {
    await ensureUserProfileExists(scan.userUid);
    final db = await getDatabase();
    await db.transaction((txn) async {
      await txn.insert('scanned_urls', scan.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);

      for (var s in signals) {
        await txn.insert('scan_risk_signals', s.toMap());
      }

      for (var h in hops) {
        await txn.insert('redirect_hops', h.toMap());
      }

      await txn.insert('link_metadata', metadata.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.insert('sync_queue', {
        'entity_type': 'scan',
        'entity_id': scan.id,
        'operation': 'upsert',
        'retry_count': 0,
        'last_error': '',
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      });

      await txn.insert('links', {
        'url': scan.rawUrl,
        'score': scan.riskScore,
        'details': signals.map((e) => '${e.triggered == 1 ? "🚨" : "✅"} ${e.signalLabel}: ${e.detail}').join('\n'),
        'date': nowString(),
        'inUpdate': 0,
      });
    });

    // Directly persist to Cloud Firestore for real-time collection creation
    await FirestoreService.saveScanDirect(scan);
  }

  static Future<List<ScanRecord>> getAllScans() async {
    final db = await getDatabase();
    final maps = await db.query('scanned_urls', orderBy: 'scanned_at DESC');
    return maps.map((m) => ScanRecord.fromMap(m)).toList();
  }

  static Future<Map<String, dynamic>?> getScanDetails(String scanId) async {
    final db = await getDatabase();
    final scanMaps = await db.query('scanned_urls', where: 'id = ?', whereArgs: [scanId]);
    if (scanMaps.isEmpty) return null;

    final scan = scanMaps.first;
    final signals = await db.query('scan_risk_signals', where: 'scan_id = ?', whereArgs: [scanId]);
    final hops = await db.query('redirect_hops', where: 'scan_id = ?', whereArgs: [scanId], orderBy: 'hop_order ASC');
    final metadata = await db.query('link_metadata', where: 'scan_id = ?', whereArgs: [scanId]);

    return {
      'scan': scan,
      'signals': signals,
      'hops': hops,
      'metadata': metadata.isNotEmpty ? metadata.first : null,
    };
  }

  // Domain Rules DAO
  static Future<void> addDomainRule(DomainRuleModel rule) async {
    await ensureUserProfileExists(rule.userUid);
    final db = await getDatabase();
    await db.insert('domain_rules', rule.toMap());
    await db.insert('sync_queue', {
      'entity_type': 'domain_rule',
      'entity_id': rule.domain,
      'operation': 'upsert',
      'retry_count': 0,
      'last_error': '',
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await FirestoreService.saveDomainRuleDirect(rule);
  }

  static Future<List<DomainRuleModel>> getDomainRules() async {
    final db = await getDatabase();
    final maps = await db.query('domain_rules', orderBy: 'created_at DESC');
    return maps.map((m) => DomainRuleModel.fromMap(m)).toList();
  }

  static Future<void> deleteDomainRule(int id) async {
    final db = await getDatabase();
    await db.delete('domain_rules', where: 'id = ?', whereArgs: [id]);
  }

  // Threat Reports DAO
  static Future<void> addThreatReport(ThreatReportModel report) async {
    await ensureUserProfileExists(report.userUid);
    final db = await getDatabase();
    await db.insert('threat_reports', report.toMap());
    await db.insert('sync_queue', {
      'entity_type': 'threat_report',
      'entity_id': report.url,
      'operation': 'upsert',
      'retry_count': 0,
      'last_error': '',
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });

    await FirestoreService.saveThreatReportDirect(report);
  }

  static Future<List<ThreatReportModel>> getThreatReports() async {
    final db = await getDatabase();
    final maps = await db.query('threat_reports', orderBy: 'created_at DESC');
    return maps.map((m) => ThreatReportModel.fromMap(m)).toList();
  }

  // Notifications DAO
  static Future<void> addNotification({
    required String title,
    required String body,
    required String type,
    String time = 'Just now',
  }) async {
    final db = await getDatabase();
    await db.insert('notifications', {
      'title': title,
      'body': body,
      'type': type,
      'time': time,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'is_read': 0,
    });

    await FirestoreService.saveNotificationDirect(title, body, type);
  }

  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final db = await getDatabase();
    return db.query('notifications', orderBy: 'timestamp DESC');
  }

  static Future<void> clearNotifications() async {
    final db = await getDatabase();
    await db.delete('notifications');
  }
}
