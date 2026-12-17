import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../database/database_schema.dart';
import '../database/db_helper.dart';
import '../theme/app_theme.dart';
import '../helpers/link_helpers.dart';
import '../routes/route_names.dart';

class ScanDetailsScreen extends StatefulWidget {
  final String scanId;

  const ScanDetailsScreen({super.key, required this.scanId});

  @override
  State<ScanDetailsScreen> createState() => _ScanDetailsScreenState();
}

class _ScanDetailsScreenState extends State<ScanDetailsScreen> {
  bool isLoading = true;
  Map<String, dynamic>? details;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => isLoading = true);
    details = await DatabaseSchema.getScanDetails(widget.scanId);
    setState(() => isLoading = false);
  }

  Future<void> _addToUpdateQueue(String rawUrl, int score, String domain) async {
    await DBHelper.addToUpdateByUrl(rawUrl, score: score, details: 'Domain: $domain');
    Get.snackbar(
      'Scheduled Updates',
      'Added $domain to scheduled re-analysis queue!',
      snackPosition: SnackPosition.BOTTOM,
      mainButton: TextButton(
        onPressed: () => Get.toNamed(RouteNames.update),
        child: const Text('VIEW QUEUE', style: TextStyle(color: AppColors.accentOrange, fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan Threat Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (details == null || details!['scan'] == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan Threat Details')),
        body: const Center(child: Text('Scan record not found.')),
      );
    }

    final scan = details!['scan'] as Map<String, dynamic>;
    final signals = (details!['signals'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final hops = (details!['hops'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final metadata = details!['metadata'] as Map<String, dynamic>?;

    final score = scan['risk_score'] as int;
    final verdict = scan['verdict'] as String;
    final rawUrl = scan['raw_url'] as String;
    final domain = scan['domain'] as String;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explainable Threat Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.update_rounded, color: AppColors.accentOrange),
            tooltip: 'Add to Scheduled Updates',
            onPressed: () => _addToUpdateQueue(rawUrl, score, domain),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Card with Score Gauge
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              children: [
                Text(
                  domain,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  rawUrl,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Chip(
                      backgroundColor: scoreColor(score).withValues(alpha: 0.2),
                      label: Text(
                        'Score: $score/100 • ${verdict.toUpperCase()}',
                        style: TextStyle(color: scoreColor(score), fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.update_rounded, size: 18, color: AppColors.accentOrange),
                  label: const Text('Add to Scheduled Updates Queue', style: TextStyle(color: AppColors.accentOrange, fontSize: 13, fontWeight: FontWeight.bold)),
                  onPressed: () => _addToUpdateQueue(rawUrl, score, domain),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Explainable Risk Signals
          const Text('Why It\'s Risky (Risk Signals Breakdown)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...signals.map((s) {
            final triggered = s['triggered'] == 1;
            return Card(
              child: ListTile(
                leading: Icon(
                  triggered ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                  color: triggered ? AppColors.danger : AppColors.safe,
                ),
                title: Text(s['signal_label'], style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(s['detail']),
              ),
            );
          }),
          const SizedBox(height: 20),

          // Redirect Chain
          const Text('Redirect Chain & Unshortener Trace', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...hops.map((h) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text('${h['hop_order']}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                ),
                title: Text(h['hop_url'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: Text('Domain: ${h['domain']} • Status: ${h['status_code']}'),
              ),
            );
          }),
          const SizedBox(height: 20),

          // Safe Link Metadata
          if (metadata != null) ...[
            const Text('Safe Link Metadata Inspector', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Page Title: ${metadata['page_title']}'),
                    const Divider(height: 20),
                    Text('Scheme: ${metadata['scheme']} (HTTPS: ${metadata['has_https'] == 1 ? "Yes" : "No"})'),
                    const Divider(height: 20),
                    Text('Subdomain Count: ${metadata['subdomain_count']}'),
                    const Divider(height: 20),
                    Text('Punycode Spoofing Detected: ${metadata['is_punycode'] == 1 ? "Yes" : "No"}'),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
