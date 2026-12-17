import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'dart:io';

import '../routes/route_names.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../services/threat_intelligence_engine.dart';
import '../models/security_models.dart';
import '../controllers/auth_controller.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key});

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  bool isAnalyzing = false;
  File? selectedImage;
  List<String> detectedUrls = [];
  String rawExtractedText = '';

  Future<void> _pickAndProcessImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile == null) return;

    setState(() {
      selectedImage = File(pickedFile.path);
      isAnalyzing = true;
      detectedUrls.clear();
      rawExtractedText = '';
    });

    try {
      final inputImage = InputImage.fromFilePath(pickedFile.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      rawExtractedText = recognizedText.text;

      // Extract URLs using Regex
      final urlRegExp = RegExp(
        r'((https?://)?(www\.)?[a-zA-Z0-9@:%._+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_+.~#?&=]*))',
        caseSensitive: false,
      );

      final matches = urlRegExp.allMatches(rawExtractedText);
      final found = <String>{};
      for (var match in matches) {
        String? url = match.group(0);
        if (url != null && url.length > 4) {
          if (!url.startsWith('http://') && !url.startsWith('https://')) {
            url = 'https://$url';
          }
          found.add(url);
        }
      }

      setState(() {
        detectedUrls = found.toList();
        isAnalyzing = false;
      });

      if (detectedUrls.isEmpty) {
        Get.snackbar('OCR Notice', 'No URLs found in the image text.', snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      setState(() => isAnalyzing = false);
      Get.snackbar('OCR Error', 'Failed to extract text: $e', snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _analyzeUrl(String url) async {
    setState(() => isAnalyzing = true);
    try {
      final auth = Get.find<AuthController>();
      final userUid = auth.firebaseUser.value?.uid ?? 'local_user';

      final result = await ThreatIntelligenceEngine.analyzeUrl(
        rawUrl: url,
        userUid: userUid,
        inputSource: 'ocr',
      );

      final scanRecord = result['scan'] as ScanRecord;
      if (!mounted) return;

      Navigator.pushNamed(
        context,
        RouteNames.scanDetails,
        arguments: scanRecord.id,
      );
    } catch (e) {
      Get.snackbar('Error', 'Failed to analyze URL: $e');
    } finally {
      if (mounted) setState(() => isAnalyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      title: 'Screenshot OCR Scanner',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.document_scanner_rounded, color: AppColors.secondary, size: 32),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Extract URLs from Images',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Upload a screenshot or capture photo to detect phishing links automatically.',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Pick Image Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 14)),
                    icon: const Icon(Icons.photo_library_rounded, color: Colors.white),
                    label: const Text('Pick Screenshot', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    onPressed: isAnalyzing ? null : () => _pickAndProcessImage(ImageSource.gallery),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    icon: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                    label: const Text('Take Photo', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: isAnalyzing ? null : () => _pickAndProcessImage(ImageSource.camera),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (selectedImage != null) ...[
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    selectedImage!,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (isAnalyzing)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),

            if (!isAnalyzing && detectedUrls.isNotEmpty) ...[
              const Text(
                'Detected URLs in Screenshot',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...detectedUrls.map((url) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(Icons.link_rounded, color: AppColors.primary),
                    title: Text(url, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: const Text('Tap to run threat inspection', style: TextStyle(fontSize: 11)),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                      child: const Text('Inspect', style: TextStyle(color: Colors.white, fontSize: 12)),
                      onPressed: () => _analyzeUrl(url),
                    ),
                  ),
                );
              }),
            ],

            if (!isAnalyzing && selectedImage != null && detectedUrls.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 36),
                    const SizedBox(height: 10),
                    const Text('No links detected in this image.', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(
                      'Extracted text:\n$rawExtractedText',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                      textAlign: TextAlign.center,
                      maxLines: 4,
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
}
