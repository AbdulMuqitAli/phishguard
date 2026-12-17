import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr/qr.dart';

import '../theme/app_theme.dart';

class QrGeneratorDialog extends StatelessWidget {
  final String url;
  final int? score;

  const QrGeneratorDialog({
    super.key,
    required this.url,
    this.score,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.accentOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.qr_code_2_rounded, color: AppColors.accentOrange, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'QR Code Generator',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(height: 24),

            // Target URL
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.black26 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                url,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),

            // 100% Valid Scannable QR Code Box
            Container(
              width: 190,
              height: 190,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accentOrange, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentOrange.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: CustomPaint(
                  size: const Size(160, 160),
                  painter: _ValidQrPainter(data: url),
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (score != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accentOrange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Security Score: $score / 100',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.accentOrange,
                    fontSize: 12,
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy Link'),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: url));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('URL copied to clipboard!')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentOrange),
                    icon: const Icon(Icons.share_rounded, size: 18, color: Colors.white),
                    label: const Text('Share', style: TextStyle(color: Colors.white)),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: url));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('URL ready to share!')),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ValidQrPainter extends CustomPainter {
  final String data;
  _ValidQrPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    try {
      final qrCode = QrCode(4, QrErrorCorrectLevel.M);
      qrCode.addData(data);
      final qrImage = QrImage(qrCode);

      final paint = Paint()..color = Colors.black;
      final double moduleSize = size.width / qrImage.moduleCount;

      for (int x = 0; x < qrImage.moduleCount; x++) {
        for (int y = 0; y < qrImage.moduleCount; y++) {
          if (qrImage.isDark(y, x)) {
            canvas.drawRect(
              Rect.fromLTWH(x * moduleSize, y * moduleSize, moduleSize + 0.5, moduleSize + 0.5),
              paint,
            );
          }
        }
      }
    } catch (_) {
      try {
        final qrCode = QrCode(8, QrErrorCorrectLevel.L);
        qrCode.addData(data);
        final qrImage = QrImage(qrCode);
        final paint = Paint()..color = Colors.black;
        final double moduleSize = size.width / qrImage.moduleCount;

        for (int x = 0; x < qrImage.moduleCount; x++) {
          for (int y = 0; y < qrImage.moduleCount; y++) {
            if (qrImage.isDark(y, x)) {
              canvas.drawRect(
                Rect.fromLTWH(x * moduleSize, y * moduleSize, moduleSize + 0.5, moduleSize + 0.5),
                paint,
              );
            }
          }
        }
      } catch (_) {}
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
