import 'package:flutter/material.dart';

import '../helpers/link_helpers.dart';
import '../routes/route_names.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';

class BatchReportScreen extends StatelessWidget {
  final Map<String, dynamic> batch;

  const BatchReportScreen({
    super.key,
    required this.batch,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final links = linksFromText(batch['urls']);

    int safeCount = links.where((l) => (l['score'] as int) >= 75).length;
    int warningCount = links.where((l) => (l['score'] as int) >= 55 && (l['score'] as int) < 75).length;
    int threatCount = links.where((l) => (l['score'] as int) < 55).length;

    return AppScaffold(
      title: 'Batch Link Report',
      body: Column(
        children: [
          // Header Stats Summary
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Batch Scan Summary',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryBadge('${links.length}', 'Total URLs', Colors.white),
                    _buildSummaryBadge('$safeCount', 'Safe', AppColors.safe),
                    _buildSummaryBadge('$warningCount', 'Suspicious', AppColors.warning),
                    _buildSummaryBadge('$threatCount', 'Threats', AppColors.danger),
                  ],
                ),
              ],
            ),
          ),

          // Link List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: links.length,
              itemBuilder: (context, index) {
                final item = links[index];
                final int score = item['score'] as int;
                final Color color = scoreColor(score);
                final String label = scoreLabel(score);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item['url'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: color.withValues(alpha: 0.5)),
                              ),
                              child: Row(
                                children: [
                                  Icon(scoreIcon(score), size: 14, color: color),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$score/100 ($label)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item['details'],
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom Generate PDF Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: const Text('GENERATE BATCH PDF REPORT'),
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    RouteNames.batchPdfReport,
                    arguments: batch,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBadge(String count, String label, Color color) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
