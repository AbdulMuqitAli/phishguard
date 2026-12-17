class ScanRecord {
  final String id;
  final String userUid;
  final String rawUrl;
  final String normalizedUrl;
  final String domain;
  final String inputSource; // manual, batch, share_sheet, qr, ocr, clipboard, demo
  final int riskScore;
  final String verdict; // safe, suspicious, phishing
  final int isOfflineFallback;
  final String syncStatus; // pending, synced, failed
  final int scannedAt;
  final int? syncedAt;

  ScanRecord({
    required this.id,
    required this.userUid,
    required this.rawUrl,
    required this.normalizedUrl,
    required this.domain,
    required this.inputSource,
    required this.riskScore,
    required this.verdict,
    required this.isOfflineFallback,
    required this.syncStatus,
    required this.scannedAt,
    this.syncedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_uid': userUid,
      'raw_url': rawUrl,
      'normalized_url': normalizedUrl,
      'domain': domain,
      'input_source': inputSource,
      'risk_score': riskScore,
      'verdict': verdict,
      'is_offline_fallback': isOfflineFallback,
      'sync_status': syncStatus,
      'scanned_at': scannedAt,
      'synced_at': syncedAt,
    };
  }

  factory ScanRecord.fromMap(Map<String, dynamic> map) {
    return ScanRecord(
      id: map['id']?.toString() ?? '',
      userUid: map['user_uid'] ?? '',
      rawUrl: map['raw_url'] ?? '',
      normalizedUrl: map['normalized_url'] ?? '',
      domain: map['domain'] ?? '',
      inputSource: map['input_source'] ?? 'manual',
      riskScore: map['risk_score'] ?? 50,
      verdict: map['verdict'] ?? 'suspicious',
      isOfflineFallback: map['is_offline_fallback'] ?? 0,
      syncStatus: map['sync_status'] ?? 'pending',
      scannedAt: map['scanned_at'] ?? DateTime.now().millisecondsSinceEpoch,
      syncedAt: map['synced_at'],
    );
  }
}

class RiskSignalModel {
  final int? id;
  final String scanId;
  final String signalCode;
  final String signalLabel;
  final int weight;
  final int triggered;
  final String detail;

  RiskSignalModel({
    this.id,
    required this.scanId,
    required this.signalCode,
    required this.signalLabel,
    required this.weight,
    required this.triggered,
    required this.detail,
  });

  Map<String, dynamic> toMap() {
    return {
      'scan_id': scanId,
      'signal_code': signalCode,
      'signal_label': signalLabel,
      'weight': weight,
      'triggered': triggered,
      'detail': detail,
    };
  }

  factory RiskSignalModel.fromMap(Map<String, dynamic> map) {
    return RiskSignalModel(
      id: map['id'],
      scanId: map['scan_id']?.toString() ?? '',
      signalCode: map['signal_code'] ?? '',
      signalLabel: map['signal_label'] ?? '',
      weight: map['weight'] ?? 10,
      triggered: map['triggered'] ?? 0,
      detail: map['detail'] ?? '',
    );
  }
}

class RedirectHopModel {
  final int? id;
  final String scanId;
  final int hopOrder;
  final String hopUrl;
  final String domain;
  final int statusCode;
  final int isFinal;

  RedirectHopModel({
    this.id,
    required this.scanId,
    required this.hopOrder,
    required this.hopUrl,
    required this.domain,
    required this.statusCode,
    required this.isFinal,
  });

  Map<String, dynamic> toMap() {
    return {
      'scan_id': scanId,
      'hop_order': hopOrder,
      'hop_url': hopUrl,
      'domain': domain,
      'status_code': statusCode,
      'is_final': isFinal,
    };
  }

  factory RedirectHopModel.fromMap(Map<String, dynamic> map) {
    return RedirectHopModel(
      id: map['id'],
      scanId: map['scan_id']?.toString() ?? '',
      hopOrder: map['hop_order'] ?? 1,
      hopUrl: map['hop_url'] ?? '',
      domain: map['domain'] ?? '',
      statusCode: map['status_code'] ?? 200,
      isFinal: map['is_final'] ?? 1,
    );
  }
}

class LinkMetadataModel {
  final int? id;
  final String scanId;
  final String scheme;
  final int hasHttps;
  final String pageTitle;
  final int subdomainCount;
  final int hasIpHost;
  final int isPunycode;
  final int domainAgeDays;

  LinkMetadataModel({
    this.id,
    required this.scanId,
    required this.scheme,
    required this.hasHttps,
    required this.pageTitle,
    required this.subdomainCount,
    required this.hasIpHost,
    required this.isPunycode,
    required this.domainAgeDays,
  });

  Map<String, dynamic> toMap() {
    return {
      'scan_id': scanId,
      'scheme': scheme,
      'has_https': hasHttps,
      'page_title': pageTitle,
      'subdomain_count': subdomainCount,
      'has_ip_host': hasIpHost,
      'is_punycode': isPunycode,
      'domain_age_days': domainAgeDays,
    };
  }

  factory LinkMetadataModel.fromMap(Map<String, dynamic> map) {
    return LinkMetadataModel(
      id: map['id'],
      scanId: map['scan_id']?.toString() ?? '',
      scheme: map['scheme'] ?? 'https',
      hasHttps: map['has_https'] ?? 1,
      pageTitle: map['page_title'] ?? 'Secured Link Preview',
      subdomainCount: map['subdomain_count'] ?? 1,
      hasIpHost: map['has_ip_host'] ?? 0,
      isPunycode: map['is_punycode'] ?? 0,
      domainAgeDays: map['domain_age_days'] ?? 365,
    );
  }
}

class DomainRuleModel {
  final int? id;
  final String userUid;
  final String domain;
  final String ruleType; // whitelist, blacklist
  final String reason;
  final String syncStatus;
  final int createdAt;

  DomainRuleModel({
    this.id,
    required this.userUid,
    required this.domain,
    required this.ruleType,
    required this.reason,
    required this.syncStatus,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'user_uid': userUid,
      'domain': domain,
      'rule_type': ruleType,
      'reason': reason,
      'sync_status': syncStatus,
      'created_at': createdAt,
    };
  }

  factory DomainRuleModel.fromMap(Map<String, dynamic> map) {
    return DomainRuleModel(
      id: map['id'],
      userUid: map['user_uid'] ?? '',
      domain: map['domain'] ?? '',
      ruleType: map['rule_type'] ?? 'whitelist',
      reason: map['reason'] ?? '',
      syncStatus: map['sync_status'] ?? 'pending',
      createdAt: map['created_at'] ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}

class ThreatReportModel {
  final int? id;
  final String userUid;
  final String url;
  final String domain;
  final String category;
  final String notes;
  final String moderationStatus; // pending, verified_phishing, false_positive
  final String syncStatus;
  final int createdAt;

  ThreatReportModel({
    this.id,
    required this.userUid,
    required this.url,
    required this.domain,
    required this.category,
    required this.notes,
    required this.moderationStatus,
    required this.syncStatus,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'user_uid': userUid,
      'url': url,
      'domain': domain,
      'category': category,
      'notes': notes,
      'moderation_status': moderationStatus,
      'sync_status': syncStatus,
      'created_at': createdAt,
    };
  }

  factory ThreatReportModel.fromMap(Map<String, dynamic> map) {
    return ThreatReportModel(
      id: map['id'],
      userUid: map['user_uid'] ?? '',
      url: map['url'] ?? '',
      domain: map['domain'] ?? '',
      category: map['category'] ?? 'Credential Harvesting',
      notes: map['notes'] ?? '',
      moderationStatus: map['moderation_status'] ?? 'pending',
      syncStatus: map['sync_status'] ?? 'pending',
      createdAt: map['created_at'] ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}
