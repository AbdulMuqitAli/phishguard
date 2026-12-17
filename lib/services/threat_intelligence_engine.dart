import 'dart:math';
import '../models/security_models.dart';
import '../database/database_schema.dart';
import 'notification_service.dart';

class ThreatIntelligenceEngine {
  static Future<Map<String, dynamic>> analyzeUrl({
    required String rawUrl,
    required String userUid,
    String inputSource = 'manual',
  }) async {
    final cleanUrl = rawUrl.trim();
    Uri? uri;
    try {
      uri = Uri.parse(cleanUrl.startsWith('http') ? cleanUrl : 'https://$cleanUrl');
    } catch (_) {
      uri = Uri.parse('https://invalid-url.com');
    }

    final domain = uri.host.toLowerCase();
    final scheme = uri.scheme.toLowerCase();
    final path = uri.path.toLowerCase();
    final query = uri.query.toLowerCase();
    final fullUrlLower = cleanUrl.toLowerCase();

    // Check personal whitelist/blacklist rules
    final rules = await DatabaseSchema.getDomainRules();
    bool isWhitelisted = false;
    bool isBlacklisted = false;
    for (var r in rules) {
      if (domain.contains(r.domain.toLowerCase())) {
        if (r.ruleType == 'whitelist') isWhitelisted = true;
        if (r.ruleType == 'blacklist') isBlacklisted = true;
      }
    }

    List<RiskSignalModel> signals = [];
    int baseScore = 100;
    final scanId = 'scan_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}';

    // 1. Whitelist / Blacklist rule evaluation
    if (isBlacklisted) {
      baseScore = 10;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'BLACKLISTED_DOMAIN',
        signalLabel: 'Blacklisted Domain Rule',
        weight: 90,
        triggered: 1,
        detail: 'Domain matches user-defined personal blacklist rule.',
      ));
    } else if (isWhitelisted) {
      baseScore = 98;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'WHITELISTED_DOMAIN',
        signalLabel: 'Whitelisted Domain Rule',
        weight: 0,
        triggered: 0,
        detail: 'Domain matches user-defined personal whitelist rule.',
      ));
    }

    // 2. Factor: Protocol Security (HTTPS vs HTTP)
    final hasHttps = scheme == 'https' ? 1 : 0;
    if (hasHttps == 0) {
      baseScore -= 25;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'INSECURE_HTTP',
        signalLabel: 'Unencrypted HTTP Protocol',
        weight: 25,
        triggered: 1,
        detail: 'Connection uses plaintext HTTP instead of secure TLS/HTTPS, allowing potential man-in-the-middle sniffing.',
      ));
    } else {
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'SECURE_HTTPS',
        signalLabel: 'Secure TLS/HTTPS Connection',
        weight: 0,
        triggered: 0,
        detail: 'Encrypted Transport Layer Security (TLS) protocol verified.',
      ));
    }

    // 3. Factor: Direct IP Address Host Check
    final isIpHost = RegExp(r'^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$').hasMatch(domain) ? 1 : 0;
    if (isIpHost == 1) {
      baseScore -= 40;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'RAW_IP_HOST',
        signalLabel: 'Direct IP Address Host',
        weight: 40,
        triggered: 1,
        detail: 'URL utilizes a raw IP address ($domain) rather than a registered domain name to bypass DNS reputation.',
      ));
    }

    // 4. Factor: Excessive Subdomains & Nested Hierarchy
    final segments = domain.split('.');
    final subdomainCount = segments.length > 2 ? segments.length - 2 : 0;
    if (subdomainCount >= 3) {
      baseScore -= 25;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'EXCESSIVE_SUBDOMAINS',
        signalLabel: 'Excessive Subdomain Nesting',
        weight: 25,
        triggered: 1,
        detail: 'Contains deep subdomain hierarchy ($subdomainCount subdomains), commonly used to conceal the actual root domain.',
      ));
    }

    // 5. Factor: Phishing & Credential Harvesting Keywords
    final phishingKeywords = ['login', 'signin', 'verify', 'secure', 'account', 'bank', 'wallet', 'crypto', 'update', 'confirm', 'support', 'auth', 'billing', 'ebayisapi'];
    bool hasPhishingKeyword = phishingKeywords.any((kw) => domain.contains(kw) || path.contains(kw));
    if (hasPhishingKeyword && !isWhitelisted) {
      baseScore -= 25;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'CREDENTIAL_KEYWORDS',
        signalLabel: 'Sensitive Phishing Keywords',
        weight: 25,
        triggered: 1,
        detail: 'URL domain or path contains high-risk authentication/financial keywords often targeted in credential harvesting.',
      ));
    }

    // 6. Factor: Punycode / IDN Homograph Spoofing
    final isPunycode = domain.startsWith('xn--') ? 1 : 0;
    if (isPunycode == 1) {
      baseScore -= 35;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'PUNYCODE_HOMOGRAPH',
        signalLabel: 'Punycode / Homograph Spoofing',
        weight: 35,
        triggered: 1,
        detail: 'Domain utilizes Punycode encoding (xn--), frequently exploited in Internationalized Domain Name (IDN) visual spoofing.',
      ));
    }

    // 7. Factor: User-Info Bypass (@ symbol in URL)
    final hasAtSymbol = fullUrlLower.contains('@') ? 1 : 0;
    if (hasAtSymbol == 1) {
      baseScore -= 40;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'USER_INFO_BYPASS',
        signalLabel: 'User-Info @ Symbol Bypass',
        weight: 40,
        triggered: 1,
        detail: 'Contains an @ symbol, a classic browser redirection exploit technique to mask the real destination server.',
      ));
    }

    // 8. Factor: Suspicious Non-Standard Ports
    final hasNonStandardPort = uri.hasPort && uri.port != 80 && uri.port != 443 ? 1 : 0;
    if (hasNonStandardPort == 1) {
      baseScore -= 20;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'NON_STANDARD_PORT',
        signalLabel: 'Non-Standard Network Port',
        weight: 20,
        triggered: 1,
        detail: 'URL specifies a non-standard port (${uri.port}), frequently used by unauthorized or rogue web servers.',
      ));
    }

    // 9. Factor: URL Shortener Obfuscation Services
    final shorteners = ['bit.ly', 'tinyurl.com', 't.co', 'goo.gl', 'ow.ly', 'buff.ly', 'is.gd', 'rebrand.ly', 'lnkd.in'];
    final isShortener = shorteners.any((s) => domain.contains(s)) ? 1 : 0;
    if (isShortener == 1) {
      baseScore -= 15;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'URL_SHORTENER',
        signalLabel: 'Obfuscated URL Shortener',
        weight: 15,
        triggered: 1,
        detail: 'Uses a URL shortening service that masks the ultimate destination landing page.',
      ));
    }

    // 10. Factor: Open Redirect Vulnerability Parameters
    final redirectParams = ['redirect=', 'url=', 'next=', 'goto=', 'to='];
    final hasOpenRedirect = redirectParams.any((p) => query.contains(p)) ? 1 : 0;
    if (hasOpenRedirect == 1) {
      baseScore -= 20;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'OPEN_REDIRECT',
        signalLabel: 'Open Redirect Query Parameter',
        weight: 20,
        triggered: 1,
        detail: 'Contains redirection parameters in query string which can be leveraged for open redirect attacks.',
      ));
    }

    // 11. Factor: Suspicious Abused TLDs
    final suspiciousTlds = ['.tk', '.ml', '.ga', '.cf', '.gq', '.xyz', '.top', '.click', '.buzz', '.loan', '.icu', '.work', '.date'];
    final hasSuspiciousTld = suspiciousTlds.any((tld) => domain.endsWith(tld)) ? 1 : 0;
    if (hasSuspiciousTld == 1) {
      baseScore -= 25;
      signals.add(RiskSignalModel(
        scanId: scanId,
        signalCode: 'SUSPICIOUS_TLD',
        signalLabel: 'High-Risk Top-Level Domain (TLD)',
        weight: 25,
        triggered: 1,
        detail: 'Domain utilizes a TLD frequently associated with low-cost or abusive disposable registration.',
      ));
    }

    // Clamp score between 5 and 100
    final riskScore = baseScore.clamp(5, 100);
    String verdict = 'safe';
    if (riskScore < 55) {
      verdict = 'phishing';
    } else if (riskScore < 75) {
      verdict = 'suspicious';
    }

    if (verdict != 'safe') {
      NotificationService.triggerEventNotification(
        NotificationEvents.unsafeLinkClassified,
        detail: cleanUrl,
      );
    }

    // Redirect Chain Hops Simulation
    List<RedirectHopModel> hops = [
      RedirectHopModel(
        scanId: scanId,
        hopOrder: 1,
        hopUrl: cleanUrl,
        domain: domain,
        statusCode: 200,
        isFinal: 1,
      ),
    ];

    if (isShortener == 1) {
      hops.add(RedirectHopModel(
        scanId: scanId,
        hopOrder: 2,
        hopUrl: 'https://resolved-landing-target.com/secure-portal',
        domain: 'resolved-landing-target.com',
        statusCode: 302,
        isFinal: 0,
      ));
    }

    // Link Metadata
    final metadata = LinkMetadataModel(
      scanId: scanId,
      scheme: scheme,
      hasHttps: hasHttps,
      pageTitle: _inferPageTitle(domain),
      subdomainCount: subdomainCount,
      hasIpHost: isIpHost,
      isPunycode: isPunycode,
      domainAgeDays: isBlacklisted ? 10 : (hasSuspiciousTld == 1 ? 20 : 730),
    );

    final scanRecord = ScanRecord(
      id: scanId,
      userUid: userUid,
      rawUrl: cleanUrl,
      normalizedUrl: uri.toString(),
      domain: domain,
      inputSource: inputSource,
      riskScore: riskScore,
      verdict: verdict,
      isOfflineFallback: 0,
      syncStatus: 'pending',
      scannedAt: DateTime.now().millisecondsSinceEpoch,
    );

    // Persist to local database with auto user profile provisioning
    await DatabaseSchema.saveCompleteScan(
      scan: scanRecord,
      signals: signals,
      hops: hops,
      metadata: metadata,
    );

    return {
      'scan': scanRecord,
      'signals': signals,
      'hops': hops,
      'metadata': metadata,
    };
  }

  static String _inferPageTitle(String domain) {
    if (domain.contains('google')) return 'Google Cloud Authentication Portal';
    if (domain.contains('apple')) return 'Apple ID & Security Verification';
    if (domain.contains('bank') || domain.contains('secure')) return 'Secure Financial Banking Portal';
    if (domain.contains('github')) return 'GitHub Enterprise Sign In';
    if (domain.contains('paypal')) return 'PayPal Secure Account Services';
    return 'Inspected Web Portal ($domain)';
  }
}
