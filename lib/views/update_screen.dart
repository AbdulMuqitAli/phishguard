import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/db_helper.dart';
import '../helpers/link_helpers.dart';
import '../routes/route_names.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';

class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  List<Map<String, dynamic>> links = [];
  bool isLoading = true;
  bool isReanalyzing = false;
  String scheduleMode = '24h'; // 'manual', '24h', '7d'

  @override
  void initState() {
    super.initState();
    _loadScheduleSetting();
    loadLinks();
  }

  Future<void> _loadScheduleSetting() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      scheduleMode = prefs.getString('update_schedule_mode') ?? '24h';
    });
  }

  Future<void> _setScheduleSetting(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('update_schedule_mode', mode);
    setState(() {
      scheduleMode = mode;
    });
    Get.snackbar(
      'Schedule Updated',
      'Auto-analysis frequency set to ${mode == '24h' ? "Every 24 Hours" : mode == '7d' ? "Every 7 Days" : "Manual Only"}.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void loadLinks() async {
    final data = await DBHelper.getUpdateLinks();
    if (!mounted) return;
    setState(() {
      links = data;
      isLoading = false;
    });
  }

  Future<void> _runBatchReanalysis() async {
    if (links.isEmpty) {
      Get.snackbar('Update Queue Empty', 'Add links to update queue first.', snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => isReanalyzing = true);
    try {
      final count = await DBHelper.reanalyzeUpdateQueue();
      loadLinks();
      Get.snackbar(
        'Batch Analysis Complete',
        'Re-analyzed $count links in your scheduled updates queue.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Error', 'Failed to re-analyze queue: $e', snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => isReanalyzing = false);
    }
  }

  Future<void> _removeItem(dynamic id) async {
    await DBHelper.removeFromUpdate(id);
    loadLinks();
    Get.snackbar('Removed', 'Link removed from update queue.', snackPosition: SnackPosition.BOTTOM);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      title: 'Scheduled Link Updates',
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async => loadLinks(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header Control Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.pureWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.accentOrange.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentOrange.withValues(alpha: 0.08),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.accentOrange.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.update_rounded,
                                color: AppColors.accentOrange,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Periodic Link Re-Analysis',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${links.length} links queued for background security updates',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'AUTO-REANALYSIS FREQUENCY:',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _buildFrequencyChip('Manual', 'manual'),
                            const SizedBox(width: 6),
                            _buildFrequencyChip('24 Hours', '24h'),
                            const SizedBox(width: 6),
                            _buildFrequencyChip('7 Days', '7d'),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accentOrange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: isReanalyzing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(Icons.sync_rounded),
                            label: Text(
                              isReanalyzing ? 'Re-analyzing Queue...' : 'Re-Analyze Queue Now',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onPressed: isReanalyzing ? null : _runBatchReanalysis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'QUEUED LINKS (${links.length})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: AppColors.textSecondaryDark,
                        ),
                      ),
                      if (links.isNotEmpty)
                        TextButton.icon(
                          icon: const Icon(Icons.cleaning_services_rounded, size: 16),
                          label: const Text('Clear All'),
                          onPressed: () async {
                            for (var item in links) {
                              await DBHelper.removeFromUpdate(item['id']);
                            }
                            loadLinks();
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  if (links.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.system_update_alt_rounded,
                            size: 64,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'No links queued for update',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Flag links from Link History, Single Scan Details, or Link Reports to monitor them periodically.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              ElevatedButton.icon(
                                icon: const Icon(Icons.history_rounded, size: 18),
                                label: const Text('Link History'),
                                onPressed: () {
                                  Navigator.pushNamed(context, RouteNames.linkHistory);
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.search_rounded, size: 18),
                                label: const Text('Analyze Link'),
                                onPressed: () {
                                  Navigator.pushNamed(context, RouteNames.analyzeLink);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else
                    ...links.map((link) {
                      final score = (link['score'] as int?) ?? 50;
                      final url = (link['url'] as String?) ?? '';
                      final date = (link['date'] as String?) ?? 'Recently';
                      final color = scoreColor(score);
                      final label = scoreLabel(score);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    scoreIcon(score),
                                    color: color,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        url,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Last Checked: $date',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: color),
                                  ),
                                  child: Text(
                                    '$score/100 • $label',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 18),
                            Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 16, color: AppColors.danger),
                                  label: const Text('Remove', style: TextStyle(color: AppColors.danger, fontSize: 12)),
                                  onPressed: () => _removeItem(link['id']),
                                ),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(Icons.analytics_rounded, size: 16),
                                  label: const Text('Report', style: TextStyle(fontSize: 12)),
                                  onPressed: () {
                                    Navigator.pushNamed(
                                      context,
                                      RouteNames.linkReport,
                                      arguments: link,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }

  Widget _buildFrequencyChip(String label, String mode) {
    final isSelected = scheduleMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => _setScheduleSetting(mode),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accentOrange.withValues(alpha: 0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.accentOrange : AppColors.borderDark.withValues(alpha: 0.5),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? AppColors.accentOrange : AppColors.textSecondaryDark,
            ),
          ),
        ),
      ),
    );
  }
}
