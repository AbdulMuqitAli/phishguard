import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import '../database/database_schema.dart';
import '../routes/route_names.dart';
import '../models/security_models.dart';

class NotificationEvents {
  static const String historyDeleted = 'history_deleted';
  static const String unsafeLinkClassified = 'unsafe_link_classified';
  static const String reportExported = 'report_exported';
  static const String dangerousQrDetected = 'dangerous_qr_detected';
  static const String clipboardLinkShared = 'clipboard_link_shared';
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Real-time reactive notifications list for instant loading
  static final RxList<Map<String, dynamic>> notifications = <Map<String, dynamic>>[].obs;

  static Future<void> initialize() async {
    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          if (payload.startsWith('scan_')) {
            Get.toNamed(RouteNames.scanDetails, arguments: payload);
          } else {
            Get.toNamed(RouteNames.notifications);
          }
        }
      },
    );

    // Load initial notifications into memory cache
    await loadNotificationsCache();

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        showLocalNotification(
          title: message.notification!.title ?? 'Security Alert',
          body: message.notification!.body ?? '',
          payload: message.data['type'] ?? 'general',
        );
      }
    });
  }

  static Future<void> loadNotificationsCache() async {
    try {
      final data = await DatabaseSchema.getNotifications();
      notifications.assignAll(data);
    } catch (_) {}
  }

  static Future<void> showLocalNotification({
    required String title,
    required String body,
    required String payload,
  }) async {
    try {
      await DatabaseSchema.addNotification(title: title, body: body, type: payload);
      await loadNotificationsCache();
    } catch (_) {}

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'phishing_detector_security_channel',
      'Security & Threat Alerts',
      channelDescription: 'Real-time alerts for security events and threat classifications',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      DateTime.now().millisecond,
      title,
      body,
      platformDetails,
      payload: payload,
    );
  }

  static Future<void> showScanResultNotification({
    required ScanRecord scan,
    required String url,
  }) async {
    final isSafe = scan.riskScore >= 75;
    final title = isSafe ? '✅ Safe Link Analyzed' : '🚨 High Threat Alert (${scan.riskScore}/100)';
    final body = isSafe
        ? 'URL: $url\nStatus: Safe (${scan.riskScore}/100). Tap to view full analysis.'
        : 'URL: $url\nWarning: Flagged as ${scan.verdict.toUpperCase()} (${scan.riskScore}/100). Tap to inspect!';

    await showLocalNotification(
      title: title,
      body: body,
      payload: scan.id,
    );
  }

  static Future<void> clearAllNotifications() async {
    try {
      await DatabaseSchema.clearNotifications();
      notifications.clear();
    } catch (_) {}
  }

  // Trigger notification for the 5 exact events
  static Future<void> triggerEventNotification(String eventType, {String detail = ''}) async {
    switch (eventType) {
      case NotificationEvents.historyDeleted:
        await showLocalNotification(
          title: 'Link History Cleared',
          body: 'All link analysis history records have been successfully deleted.',
          payload: eventType,
        );
        break;
      case NotificationEvents.unsafeLinkClassified:
        await showLocalNotification(
          title: '🚨 Dangerous Phishing Link Detected!',
          body: detail.isNotEmpty
              ? 'Warning: "$detail" was classified as high risk or phishing!'
              : 'Warning: A scanned link was classified as unsafe/phishing!',
          payload: eventType,
        );
        break;
      case NotificationEvents.reportExported:
        await showLocalNotification(
          title: 'Report Exported',
          body: detail.isNotEmpty
              ? 'Successfully exported analysis report: $detail'
              : 'Analysis security report successfully exported.',
          payload: eventType,
        );
        break;
      case NotificationEvents.dangerousQrDetected:
        await showLocalNotification(
          title: '⚠️ Dangerous QR Code Warning!',
          body: detail.isNotEmpty
              ? 'The scanned QR code points to a malicious URL: $detail'
              : 'The scanned QR code was flagged as unsafe!',
          payload: eventType,
        );
        break;
      case NotificationEvents.clipboardLinkShared:
        await showLocalNotification(
          title: 'Clipboard Link Imported',
          body: detail.isNotEmpty
              ? 'Automatically picked up and analyzed link from clipboard: $detail'
              : 'Link successfully imported from clipboard for analysis.',
          payload: eventType,
        );
        break;
    }
  }
}
