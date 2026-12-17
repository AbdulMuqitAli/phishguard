import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database/database_schema.dart';
import '../models/security_models.dart';
import '../theme/app_theme.dart';

class SecurityAnalyticsScreen extends StatefulWidget {
  const SecurityAnalyticsScreen({super.key});

  @override
  State<SecurityAnalyticsScreen> createState() => _SecurityAnalyticsScreenState();
}

class _SecurityAnalyticsScreenState extends State<SecurityAnalyticsScreen> {
  bool isLoading = true;
  List<ScanRecord> scans = [];
  int safeCount = 0;
  int suspiciousCount = 0;
  int phishingCount = 0;
  int syncedCount = 0;
  int pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    scans = await DatabaseSchema.getAllScans();

    safeCount = scans.where((s) => s.verdict == 'safe').length;
    suspiciousCount = scans.where((s) => s.verdict == 'suspicious').length;
    phishingCount = scans.where((s) => s.verdict == 'phishing').length;
    syncedCount = scans.where((s) => s.syncStatus == 'synced').length;
    pendingCount = scans.length - syncedCount;

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final totalThreats = safeCount + suspiciousCount + phishingCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Analytics Dashboard'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Overview Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          'Total Scans',
                          scans.length.toString(),
                          Icons.analytics_outlined,
                          AppColors.accentOrange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          'High Risk',
                          phishingCount.toString(),
                          Icons.gpp_bad_outlined,
                          AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          'Synced Cloud',
                          syncedCount.toString(),
                          Icons.cloud_done_outlined,
                          AppColors.safe,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          'Pending Sync',
                          pendingCount.toString(),
                          Icons.cloud_queue_outlined,
                          AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Verdict Distribution Chart
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Threat Verdict Breakdown',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 200,
                            child: (scans.isEmpty || totalThreats == 0)
                                ? const Center(
                                    child: Text(
                                      'No scan records available yet.\nPerform a scan to view analytics.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: AppColors.textSecondaryLight),
                                    ),
                                  )
                                : PieChart(
                                    PieChartData(
                                      sectionsSpace: 4,
                                      centerSpaceRadius: 40,
                                      sections: [
                                        PieChartSectionData(
                                          color: AppColors.safe,
                                          value: safeCount > 0 ? safeCount.toDouble() : 0.001,
                                          title: '$safeCount',
                                          radius: 50,
                                          titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                        ),
                                        PieChartSectionData(
                                          color: AppColors.warning,
                                          value: suspiciousCount > 0 ? suspiciousCount.toDouble() : 0.001,
                                          title: '$suspiciousCount',
                                          radius: 50,
                                          titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                        ),
                                        PieChartSectionData(
                                          color: AppColors.danger,
                                          value: phishingCount > 0 ? phishingCount.toDouble() : 0.001,
                                          title: '$phishingCount',
                                          radius: 50,
                                          titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 16),
                          // Use Wrap instead of Row to prevent 21px overflow on narrower viewports
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              _buildLegendIndicator(AppColors.safe, 'Safe ($safeCount)'),
                              _buildLegendIndicator(AppColors.warning, 'Suspicious ($suspiciousCount)'),
                              _buildLegendIndicator(AppColors.danger, 'Malicious ($phishingCount)'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color, fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Widget _buildLegendIndicator(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
