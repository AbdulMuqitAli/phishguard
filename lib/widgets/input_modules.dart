import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../theme/app_theme.dart';
import '../services/notification_service.dart';

class DemoSampleBar extends StatelessWidget {
  final Function(String) onSelectUrl;

  const DemoSampleBar({super.key, required this.onSelectUrl});

  @override
  Widget build(BuildContext context) {
    final samples = [
      {'label': 'Safe Google', 'url': 'https://www.google.com'},
      {'label': 'Shortened Bit.ly', 'url': 'https://bit.ly/3xSecureLogin'},
      {'label': 'Suspicious IP', 'url': 'http://192.168.1.55/bank-verify'},
      {'label': 'Punycode Spoof', 'url': 'https://xn--pple-43d.com/login'},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.science_outlined, size: 16, color: AppColors.primary),
              SizedBox(width: 6),
              Text(
                'Demo / Grading Sample Presets',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: samples.map((s) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                    label: Text(s['label']!),
                    onPressed: () => onSelectUrl(s['url']!),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final MobileScannerController controller = MobileScannerController();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code URL'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on, color: Colors.white),
            onPressed: () => controller.toggleTorch(),
          ),
        ],
      ),
      body: MobileScanner(
        controller: controller,
        onDetect: (capture) {
          final List<Barcode> barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            if (barcode.rawValue != null) {
              final scannedUrl = barcode.rawValue!;
              controller.stop();
              if (scannedUrl.contains('http://') || scannedUrl.contains('192.168') || scannedUrl.contains('login') || scannedUrl.contains('verify')) {
                NotificationService.triggerEventNotification(
                  NotificationEvents.dangerousQrDetected,
                  detail: scannedUrl,
                );
              }
              Get.back(result: scannedUrl);
              break;
            }
          }
        },
      ),
    );
  }
}

class OcrScannerHelper {
  static final ImagePicker _picker = ImagePicker();

  static Future<String?> pickAndExtractUrl() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return null;

      final inputImage = InputImage.fromFilePath(image.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      // Search for URL pattern in recognized text
      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          final text = line.text.trim();
          if (text.startsWith('http://') || text.startsWith('https://') || text.contains('.com') || text.contains('.org')) {
            return text.contains('http') ? text : 'https://$text';
          }
        }
      }

      // Return first non-empty line or full text if no strict URL format found
      if (recognizedText.text.isNotEmpty) {
        final firstLine = recognizedText.text.split('\n').first.trim();
        return firstLine.isNotEmpty ? firstLine : null;
      }
    } catch (e) {
      Get.snackbar('OCR Error', 'Failed to extract text from image: $e');
    }
    return null;
  }
}
