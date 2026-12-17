import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/route_names.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/qr_generator_dialog.dart';
import '../services/threat_intelligence_engine.dart';
import '../models/security_models.dart';
import '../controllers/auth_controller.dart';
import '../services/notification_service.dart';

class AnalyzeLinkScreen extends StatefulWidget {
  final String? initialUrl;
  const AnalyzeLinkScreen({super.key, this.initialUrl});

  @override
  State<AnalyzeLinkScreen> createState() => _AnalyzeLinkScreenState();
}

class _AnalyzeLinkScreenState extends State<AnalyzeLinkScreen>
    with SingleTickerProviderStateMixin {
  final controller = TextEditingController();
  bool isLoading = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.initialUrl != null && widget.initialUrl!.trim().isNotEmpty) {
      controller.text = widget.initialUrl!.trim();
      NotificationService.triggerEventNotification(
        NotificationEvents.clipboardLinkShared,
        detail: widget.initialUrl!,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _analyze();
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _analyze() async {
    FocusScope.of(context).unfocus();

    String url = controller.text.trim();
    if (url.isEmpty) {
      url = 'https://example.com';
    }

    setState(() {
      isLoading = true;
    });

    try {
      final auth = Get.find<AuthController>();
      final userUid = auth.firebaseUser.value?.uid ?? 'local_user';

      final result = await ThreatIntelligenceEngine.analyzeUrl(
        rawUrl: url,
        userUid: userUid,
        inputSource: 'manual',
      ).timeout(const Duration(seconds: 10));

      final scanRecord = result['scan'] as ScanRecord;

      if (!mounted) return;

      Navigator.pushNamed(
        context,
        RouteNames.scanDetails,
        arguments: scanRecord.id,
      );
    } catch (e) {
      if (!mounted) return;
      Get.snackbar('Analysis Error', 'Failed to analyze URL: $e', snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _showQrGenerator() {
    final url = controller.text.trim();
    if (url.isEmpty) {
      Get.snackbar('Notice', 'Please enter a URL first to generate its QR code.');
      return;
    }
    showDialog(
      context: context,
      builder: (_) => QrGeneratorDialog(url: url),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final samples = [
      'https://google.com',
      'http://test-phishing-login.com',
      'https://flutter.dev',
      'http://bank-security-verify-free.net',
    ];

    return AppScaffold(
      title: 'Single Link Analysis',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Description Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.pureWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accentOrange.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.radar_rounded,
                      color: AppColors.accentOrange,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Dedicated URL Threat Inspection',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Enter any URL or use the quick navigation buttons below for QR Scanner and OCR.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Navigation to Separate QR & OCR Screens
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.qr_code_scanner, color: AppColors.accentOrange),
                    label: const Text('QR Scanner Screen'),
                    onPressed: () => Navigator.pushNamed(context, RouteNames.qrScanner),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.document_scanner_rounded, color: AppColors.accentOrange),
                    label: const Text('OCR Screenshot'),
                    onPressed: () => Navigator.pushNamed(context, RouteNames.ocr),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Input Field
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Target URL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: const Text('Generate QR'),
                  onPressed: _showQrGenerator,
                ),
              ],
            ),
            const SizedBox(height: 8),

            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: 'https://example.com/path',
                prefixIcon: const Icon(Icons.link_rounded, color: AppColors.accentOrange),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          setState(() {
                            controller.clear();
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                setState(() {});
              },
            ),

            const SizedBox(height: 20),

            // Quick Samples
            Text(
              'Sample URLs to test',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: samples.map((sample) {
                return ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 16, color: AppColors.accentOrange),
                  label: Text(
                    sample,
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor: isDark ? AppColors.cardDark : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppColors.borderLight),
                  ),
                  onPressed: () {
                    setState(() {
                      controller.text = sample;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 32),

            // Submit Button with Pulsing Animation
            ScaleTransition(
              scale: isLoading ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    color: isLoading ? AppColors.accentOrangeDark : AppColors.accentOrange,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentOrange.withValues(alpha: isLoading ? 0.6 : 0.35),
                        blurRadius: isLoading ? 16 : 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isLoading ? null : _analyze,
                    child: isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              ),
                              SizedBox(width: 12),
                              Text(
                                'ANALYZING THREAT SIGNALS...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.radar_rounded, color: Colors.white, size: 22),
                              SizedBox(width: 8),
                              Text(
                                'ANALYZE NOW',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
