import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:get/get.dart';

import '../theme/app_theme.dart';
import '../services/threat_intelligence_engine.dart';
import '../models/security_models.dart';
import '../controllers/auth_controller.dart';
import '../routes/route_names.dart';
import '../services/notification_service.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with SingleTickerProviderStateMixin {
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool isScanned = false;
  bool torchOn = false;
  late AnimationController _laserController;
  late Animation<double> _laserAnimation;

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _laserAnimation = Tween<double>(begin: -120.0, end: 120.0).animate(
      CurvedAnimation(parent: _laserController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    _laserController.dispose();
    super.dispose();
  }

  void _handleDetected(BarcodeCapture capture) async {
    if (isScanned) return;
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? code = barcode.rawValue;
      if (code != null && code.isNotEmpty) {
        setState(() => isScanned = true);

        NotificationService.triggerEventNotification(
          NotificationEvents.dangerousQrDetected,
          detail: code,
        );

        try {
          final auth = Get.find<AuthController>();
          final userUid = auth.firebaseUser.value?.uid ?? 'local_user';

          final result = await ThreatIntelligenceEngine.analyzeUrl(
            rawUrl: code,
            userUid: userUid,
            inputSource: 'qr',
          );

          final scanRecord = result['scan'] as ScanRecord;

          if (!mounted) return;
          Navigator.pushReplacementNamed(
            context,
            RouteNames.scanDetails,
            arguments: scanRecord.id,
          );
        } catch (e) {
          Get.snackbar('Error', 'Failed to analyze QR URL: $e');
          setState(() => isScanned = false);
        }
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _handleDetected,
          ),

          // Animated Laser Scan Viewfinder Overlay
          Center(
            child: SizedBox(
              width: 250,
              height: 250,
              child: Stack(
                children: [
                  // Corner borders
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.accentOrange.withValues(alpha: 0.8), width: 3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  // Animated Laser Line
                  AnimatedBuilder(
                    animation: _laserAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _laserAnimation.value),
                        child: Container(
                          height: 3,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.accentOrange,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accentOrange,
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Overlay header & controls
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Text(
                        'QR Code Scanner',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                              color: torchOn ? AppColors.accentOrange : Colors.white70,
                            ),
                            onPressed: () async {
                              await controller.toggleTorch();
                              setState(() => torchOn = !torchOn);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white70),
                            onPressed: () => controller.switchCamera(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  margin: const EdgeInsets.all(32),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Text(
                    'Align QR code within frame to inspect URL threat level',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
