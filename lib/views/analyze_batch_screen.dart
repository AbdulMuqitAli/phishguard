import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../database/db_helper.dart';
import '../routes/route_names.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';

class AnalyzeBatchScreen extends StatefulWidget {
  const AnalyzeBatchScreen({super.key});

  @override
  State<AnalyzeBatchScreen> createState() => _AnalyzeBatchScreenState();
}

class _AnalyzeBatchScreenState extends State<AnalyzeBatchScreen> {
  final controller = TextEditingController();
  bool isLoading = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  int get urlCount {
    return controller.text
        .split('\n')
        .where((u) => u.trim().isNotEmpty)
        .length;
  }

  void _analyzeBatch() async {
    FocusScope.of(context).unfocus();

    List<String> urls = controller.text
        .split('\n')
        .where((u) => u.trim().isNotEmpty)
        .take(20)
        .toList();

    if (urls.isEmpty) {
      urls = [
        'https://example.com',
        'http://test-site.com',
        'https://flutter.dev',
      ];
    }

    setState(() {
      isLoading = true;
    });

    final batch = await DBHelper.addBatch(urls);

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    Navigator.pushNamed(
      context,
      RouteNames.batchReport,
      arguments: batch,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      title: 'Analyze Batch Links',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Description Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.view_headline_rounded,
                    color: AppColors.secondary,
                    size: 32,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Multi-URL Threat Scanner',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Paste multiple URLs (one per line, up to 20 links) for bulk threat detection.',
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

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Paste URLs List',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$urlCount / 20 Links',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            TextField(
              controller: controller,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: "https://example1.com\nhttps://example2.org\nhttp://suspicious-site.net",
                alignLabelWithHint: true,
              ),
              onChanged: (val) {
                setState(() {});
              },
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.content_paste_rounded, size: 18),
                    label: const Text('Paste Clipboard'),
                    onPressed: () async {
                      final data = await Clipboard.getData(Clipboard.kTextPlain);
                      if (data?.text != null) {
                        setState(() {
                          controller.text = data!.text!;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.playlist_add_rounded, size: 18),
                    label: const Text('Insert Sample'),
                    onPressed: () {
                      setState(() {
                        controller.text =
                            "https://google.com\nhttp://phishing-site-test.com\nhttps://flutter.dev\nhttp://free-gift-login.net";
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 10,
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
                  onPressed: isLoading ? null : _analyzeBatch,
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.playlist_add_check_rounded, color: Colors.white, size: 24),
                            SizedBox(width: 8),
                            Text(
                              'ANALYZE BATCH NOW',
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
          ],
        ),
      ),
    );
  }
}
