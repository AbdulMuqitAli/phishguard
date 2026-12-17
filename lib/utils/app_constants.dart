class AppConstants {
  static const String appName = 'Phishing Detector & Link Analyzer';
  static const String dbName = 'link_analyzer.db';
  static const int dbVersion = 2;
}

class NotificationEvents {
  static const String historyDeleted = 'history_deleted';
  static const String unsafeLinkClassified = 'unsafe_link_classified';
  static const String reportExported = 'report_exported';
  static const String dangerousQrDetected = 'dangerous_qr_detected';
  static const String clipboardLinkShared = 'clipboard_link_shared';
}
