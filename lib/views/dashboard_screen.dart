import 'package:flutter/material.dart';

import '../helpers/link_helpers.dart';
import '../routes/route_names.dart';
import '../routes/custom_transitions.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/input_modules.dart' hide QrScannerScreen;
import '../widgets/qr_generator_dialog.dart';
import '../database/database_schema.dart';

import 'analyze_link_screen.dart';
import 'analyze_batch_screen.dart';
import 'qr_scanner_screen.dart';
import 'link_history_screen.dart';
import 'domain_rules_screen.dart';
import 'threat_reports_screen.dart';
import 'security_analytics_screen.dart';
import 'pdf_report_screen.dart';
import 'batch_report_screen.dart';
import 'update_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedCategory = 0; // 0: All, 1: Analysis, 2: Reports, 3: History
  int totalScans = 0;
  int safeScans = 0;
  int threatScans = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final scans = await DatabaseSchema.getAllScans();
      if (mounted) {
        setState(() {
          totalScans = scans.length;
          safeScans = scans.where((s) => s.verdict == 'safe').length;
          threatScans = scans.where((s) => s.verdict != 'safe').length;
        });
      }
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sampleLink = {
      'url': 'https://example.com',
      'score': getScore('https://example.com'),
      'details': getDetails('https://example.com'),
    };

    final allActions = [
      {
        'title': 'Scan Single Link',
        'subtitle': 'Instant URL threat scan',
        'icon': Icons.radar_rounded,
        'category': 1,
        'color': AppColors.accentOrange,
        'route': RouteNames.analyzeLink,
      },
      {
        'title': 'Scan Batch Links',
        'subtitle': 'Bulk multi-URL analysis',
        'icon': Icons.view_headline_rounded,
        'category': 1,
        'color': AppColors.accentOrange,
        'route': RouteNames.analyzeBatch,
      },
      {
        'title': 'Scan QR Code',
        'subtitle': 'Decode & verify QR URLs',
        'icon': Icons.qr_code_scanner_rounded,
        'category': 1,
        'color': AppColors.accentOrange,
        'onTap': () async {
          await Navigator.push(
            context,
            CustomPageRoute(child: const QrScannerScreen()),
          );
          if (!context.mounted) return;
          await _loadStats();
        },
      },
      {
        'title': 'Generate QR Code',
        'subtitle': 'Create scannable link QR',
        'icon': Icons.qr_code_2_rounded,
        'category': 1,
        'color': AppColors.accentOrange,
        'onTap': () {
          final textController = TextEditingController();
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('Enter URL for QR Code'),
              content: TextField(
                controller: textController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  hintText: 'https://example.com',
                  prefixIcon: Icon(Icons.link_rounded, color: AppColors.accentOrange),
                ),
                autofocus: true,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentOrange),
                  onPressed: () {
                    final val = textController.text.trim();
                    Navigator.pop(ctx);
                    if (val.isNotEmpty) {
                      showDialog(
                        context: context,
                        builder: (_) => QrGeneratorDialog(url: val),
                      );
                    }
                  },
                  child: const Text('Generate QR', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        },
      },
      {
        'title': 'Screenshot OCR',
        'subtitle': 'Extract text/URLs from image',
        'icon': Icons.image_search_rounded,
        'category': 1,
        'color': AppColors.accentOrange,
        'onTap': () async {
          final extracted = await OcrScannerHelper.pickAndExtractUrl();
          if (!context.mounted) return;
          if (extracted != null) {
            Navigator.pushNamed(context, RouteNames.analyzeLink);
          }
        },
      },
      {
        'title': 'Clipboard Inspector',
        'subtitle': 'Inspect copied link instantly',
        'icon': Icons.content_paste_rounded,
        'category': 1,
        'color': AppColors.accentOrange,
        'route': RouteNames.analyzeLink,
      },
      {
        'title': 'Redirect Tracer',
        'subtitle': 'Safely unshorten URL hops',
        'icon': Icons.alt_route_rounded,
        'category': 2,
        'color': AppColors.accentOrange,
        'route': RouteNames.linkHistory,
      },
      {
        'title': 'Domain Rules',
        'subtitle': 'Manage whitelist & blacklist',
        'icon': Icons.rule_rounded,
        'category': 3,
        'color': AppColors.accentOrange,
        'route': RouteNames.domainRules,
      },
      {
        'title': 'Report Phishing',
        'subtitle': 'Submit malicious URL report',
        'icon': Icons.report_gmailerrorred_rounded,
        'category': 3,
        'color': AppColors.danger,
        'route': RouteNames.threatReports,
      },
      {
        'title': 'Scheduled Link Updates',
        'subtitle': 'Auto-reanalyze queued links & alerts',
        'icon': Icons.update_rounded,
        'category': 2,
        'color': AppColors.accentOrange,
        'route': RouteNames.update,
      },
      {
        'title': 'Security Analytics',
        'subtitle': 'Verdicts & telemetry stats',
        'icon': Icons.analytics_rounded,
        'category': 4,
        'color': AppColors.accentOrange,
        'route': RouteNames.securityAnalytics,
      },
      {
        'title': 'Export PDF Report',
        'subtitle': 'Professional security PDF',
        'icon': Icons.picture_as_pdf_rounded,
        'category': 2,
        'color': AppColors.accentOrange,
        'route': RouteNames.pdfReport,
        'args': sampleLink,
      },
    ];

    final filteredActions = selectedCategory == 0
        ? allActions
        : allActions.where((a) => a['category'] == selectedCategory).toList();

    return AppScaffold(
      title: 'PhishGuard • SOC',
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Futuristic Cyber Command Center Header (App Icon & Zero Overflows)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.pureWhite,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.accentOrange.withValues(alpha: 0.4),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentOrange.withValues(alpha: 0.1),
                    blurRadius: 15,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: AppColors.accentOrange.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.accentOrange, width: 1),
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/app_icon.webp',
                                  width: 32,
                                  height: 32,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'PhishGuard Core',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 1),
                                  Text(
                                    'STATUS: ACTIVE',
                                    style: TextStyle(
                                      color: AppColors.accentOrange,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.8,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.safe.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.safe, width: 1.2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.shield_rounded, color: AppColors.safe, size: 11),
                            SizedBox(width: 3),
                            Text(
                              'SECURE',
                              style: TextStyle(
                                color: AppColors.safe,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Tactical Telemetry Stats Grid
                  Row(
                    children: [
                      _buildTelemetryCard(context, 'TOTAL SCANS', totalScans.toString(), Icons.travel_explore_rounded, isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                      const SizedBox(width: 8),
                      _buildTelemetryCard(context, 'SAFE', safeScans.toString(), Icons.verified_user_rounded, AppColors.safe),
                      const SizedBox(width: 8),
                      _buildTelemetryCard(context, 'THREATS', threatScans.toString(), Icons.gpp_bad_rounded, AppColors.danger),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Demo Sample Bar
            DemoSampleBar(
              onSelectUrl: (url) async {
                await Navigator.push(context, CustomPageRoute(child: const AnalyzeLinkScreen()));
                await _loadStats();
              },
            ),
            const SizedBox(height: 14),

            // Quick Access Command Hub
            Row(
              children: [
                Expanded(child: _buildHubButton(context, 'Analytics', Icons.analytics_outlined, AppColors.accentOrange, () async { await Navigator.push(context, CustomPageRoute(child: const SecurityAnalyticsScreen())); await _loadStats(); })),
                const SizedBox(width: 8),
                Expanded(child: _buildHubButton(context, 'Rules', Icons.rule_rounded, AppColors.accentOrange, () async { await Navigator.push(context, CustomPageRoute(child: const DomainRulesScreen())); await _loadStats(); })),
                const SizedBox(width: 8),
                Expanded(child: _buildHubButton(context, 'Updates', Icons.update_rounded, AppColors.accentOrange, () async { await Navigator.push(context, CustomPageRoute(child: const UpdateScreen())); await _loadStats(); })),
                const SizedBox(width: 8),
                Expanded(child: _buildHubButton(context, 'Reports', Icons.report_gmailerrorred, AppColors.danger, () async { await Navigator.push(context, CustomPageRoute(child: const ThreatReportsScreen())); await _loadStats(); })),
              ],
            ),

            const SizedBox(height: 16),

            // Category Filter Bar
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCategoryChip('All Modules', 0),
                  const SizedBox(width: 8),
                  _buildCategoryChip('Analysis Tools', 1),
                  const SizedBox(width: 8),
                  _buildCategoryChip('Intelligence & Reports', 2),
                  const SizedBox(width: 8),
                  _buildCategoryChip('Rules & Sync', 3),
                  const SizedBox(width: 8),
                  _buildCategoryChip('Awareness', 4),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Futuristic Cyber Action Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.28,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: filteredActions.length,
              itemBuilder: (context, index) {
                final item = filteredActions[index];
                final iconColor = item['color'] as Color;

                return InkWell(
                  onTap: () async {
                    final onTapFn = item['onTap'];
                    if (onTapFn is Function) {
                      await onTapFn();
                      await _loadStats();
                      return;
                    }
                    final route = item['route'] as String?;
                    if (route != null) {
                      final args = item['args'];
                      Widget targetScreen;
                      if (route == RouteNames.analyzeLink) {
                        targetScreen = AnalyzeLinkScreen(initialUrl: args as String?);
                      } else if (route == RouteNames.analyzeBatch) {
                        targetScreen = const AnalyzeBatchScreen();
                      } else if (route == RouteNames.qrScanner) {
                        targetScreen = const QrScannerScreen();
                      } else if (route == RouteNames.linkHistory) {
                        targetScreen = const LinkHistoryScreen();
                      } else if (route == RouteNames.domainRules) {
                        targetScreen = const DomainRulesScreen();
                      } else if (route == RouteNames.threatReports) {
                        targetScreen = const ThreatReportsScreen();
                      } else if (route == RouteNames.securityAnalytics) {
                        targetScreen = const SecurityAnalyticsScreen();
                      } else if (route == RouteNames.pdfReport && args != null) {
                        targetScreen = PdfReportScreen(link: args as Map<String, dynamic>);
                      } else if (route == RouteNames.batchReport && args != null) {
                        targetScreen = BatchReportScreen(batch: args as Map<String, dynamic>);
                      } else if (route == RouteNames.update) {
                        targetScreen = const UpdateScreen();
                      } else {
                        targetScreen = const DashboardScreen();
                      }

                      await Navigator.push(context, CustomPageRoute(child: targetScreen));
                      await _loadStats();
                    }
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : AppColors.cardLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: iconColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: iconColor.withValues(alpha: 0.3)),
                              ),
                              child: Icon(
                                item['icon'] as IconData,
                                color: iconColor,
                                size: 20,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.accentOrange.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 12,
                                color: AppColors.accentOrange,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title'] as String,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item['subtitle'] as String,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String label, int index) {
    final isSelected = selectedCategory == index;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          color: isSelected ? Colors.white : AppColors.accentOrange,
          fontSize: 12,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.accentOrange,
      backgroundColor: AppColors.accentOrange.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? AppColors.accentOrange : AppColors.accentOrange.withValues(alpha: 0.3),
        ),
      ),
      onSelected: (val) {
        setState(() {
          selectedCategory = index;
        });
      },
    );
  }

  Widget _buildTelemetryCard(BuildContext context, String label, String value, IconData icon, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 1.2),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      fontFamily: 'monospace',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    style: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHubButton(BuildContext context, String label, IconData icon, Color color, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 62,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.pureWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
