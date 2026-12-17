import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'controllers/auth_controller.dart';
import 'firebase_options.dart';
import 'routes/route_names.dart';
import 'routes/custom_transitions.dart';
import 'theme/app_theme.dart';
import 'services/notification_service.dart';
import 'services/threat_intelligence_engine.dart';
import 'models/security_models.dart';

import 'views/splash_screen.dart';
import 'views/login_screen.dart';
import 'views/register_screen.dart';
import 'views/forgot_password_screen.dart';
import 'views/dashboard_screen.dart';
import 'views/settings_screen.dart';
import 'views/notification_screen.dart';
import 'views/about_screen.dart';
import 'views/profile_screen.dart';
import 'views/analyze_link_screen.dart';
import 'views/link_report_screen.dart';
import 'views/pdf_report_screen.dart';
import 'views/analyze_batch_screen.dart';
import 'views/batch_report_screen.dart';
import 'views/batch_pdf_report_screen.dart';
import 'views/link_history_screen.dart';
import 'views/batch_history_screen.dart';
import 'views/update_screen.dart';
import 'views/security_analytics_screen.dart';
import 'views/domain_rules_screen.dart';
import 'views/threat_reports_screen.dart';
import 'views/scan_details_screen.dart';
import 'views/qr_scanner_screen.dart';
import 'views/ocr_screen.dart';

final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(ThemeMode.dark);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await NotificationService.initialize();
  Get.put(AuthController(), permanent: true);
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const platform = MethodChannel('app.share/intent');

  @override
  void initState() {
    super.initState();
    platform.setMethodCallHandler(_handleMethodCall);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSharedIntent();
    });
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onSharedText') {
      final String? sharedText = call.arguments as String?;
      if (sharedText != null && sharedText.trim().isNotEmpty) {
        await _handleInterceptedUrl(sharedText);
      }
    } else if (call.method == 'openScanDetails') {
      final String? scanId = call.arguments as String?;
      if (scanId != null && scanId.isNotEmpty) {
        Get.toNamed(RouteNames.scanDetails, arguments: scanId);
      }
    }
  }

  Future<void> _checkSharedIntent() async {
    try {
      final String? scanId = await platform.invokeMethod('getInitialScanId');
      if (scanId != null && scanId.isNotEmpty) {
        Get.toNamed(RouteNames.scanDetails, arguments: scanId);
        return;
      }
      final String? sharedText = await platform.invokeMethod('getInitialSharedText');
      if (sharedText != null && sharedText.trim().isNotEmpty) {
        await _handleInterceptedUrl(sharedText);
      }
    } catch (e) {
      print("Share intent method channel error: $e");
    }
  }

  Future<void> _handleInterceptedUrl(String rawText) async {
    final url = _extractUrlFromSharedText(rawText);
    if (url.isEmpty) return;

    try {
      final auth = Get.find<AuthController>();
      final userUid = auth.firebaseUser.value?.uid ?? 'local_user';

      // Analyze silently in background without taking over screen
      final result = await ThreatIntelligenceEngine.analyzeUrl(
        rawUrl: url,
        userUid: userUid,
        inputSource: 'browser_intercept',
      );

      final scanRecord = result['scan'] as ScanRecord;

      // Deliver analysis result directly as a local notification
      await NotificationService.showScanResultNotification(
        scan: scanRecord,
        url: url,
      );
    } catch (e) {
      print("Background share intent analysis error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, currentMode, child) {
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'PhishGuard',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          initialRoute: RouteNames.splash,
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case RouteNames.splash:
                return CustomPageRoute(child: const SplashScreen());
              case RouteNames.login:
                return CustomPageRoute(child: const LoginScreen());
              case RouteNames.register:
                return CustomPageRoute(child: const RegisterScreen());
              case RouteNames.forgotPassword:
                return CustomPageRoute(child: const ForgotPasswordScreen());
              case RouteNames.dashboard:
                return CustomPageRoute(child: const DashboardScreen());
              case RouteNames.settings:
                return CustomPageRoute(child: const SettingsScreen());
              case RouteNames.notifications:
                return CustomPageRoute(child: const NotificationScreen());
              case RouteNames.about:
                return CustomPageRoute(child: const AboutScreen());
              case RouteNames.profile:
                return CustomPageRoute(child: const ProfileScreen());
              case RouteNames.analyzeLink:
                final initialUrl = settings.arguments as String?;
                return CustomPageRoute(child: AnalyzeLinkScreen(initialUrl: initialUrl));
              case RouteNames.linkReport:
                final link = settings.arguments as Map<String, dynamic>;
                return CustomPageRoute(child: LinkReportScreen(link: link));
              case RouteNames.pdfReport:
                final link = settings.arguments as Map<String, dynamic>;
                return CustomPageRoute(child: PdfReportScreen(link: link));
              case RouteNames.analyzeBatch:
                return CustomPageRoute(child: const AnalyzeBatchScreen());
              case RouteNames.batchReport:
                final batch = settings.arguments as Map<String, dynamic>;
                return CustomPageRoute(child: BatchReportScreen(batch: batch));
              case RouteNames.batchPdfReport:
                final batch = settings.arguments as Map<String, dynamic>;
                return CustomPageRoute(child: BatchPdfReportScreen(batch: batch));
              case RouteNames.linkHistory:
                return CustomPageRoute(child: const LinkHistoryScreen());
              case RouteNames.batchHistory:
                return CustomPageRoute(child: const BatchHistoryScreen());
              case RouteNames.update:
                return CustomPageRoute(child: const UpdateScreen());
              case RouteNames.securityAnalytics:
                return CustomPageRoute(child: const SecurityAnalyticsScreen());
              case RouteNames.domainRules:
                return CustomPageRoute(child: const DomainRulesScreen());
              case RouteNames.threatReports:
                return CustomPageRoute(child: const ThreatReportsScreen());
              case RouteNames.qrScanner:
                return CustomPageRoute(child: const QrScannerScreen());
              case RouteNames.ocr:
                return CustomPageRoute(child: const OcrScreen());
              case RouteNames.scanDetails:
                final args = settings.arguments;
                String scanId = '';
                if (args is Map<String, dynamic>) {
                  scanId = args['id']?.toString() ?? '';
                } else {
                  scanId = args?.toString() ?? '';
                }
                return CustomPageRoute(child: ScanDetailsScreen(scanId: scanId));
              default:
                return CustomPageRoute(
                  child: const Scaffold(
                    body: Center(child: Text('Page not found')),
                  ),
                );
            }
          },
        );
      },
    );
  }
}

String _extractUrlFromSharedText(String text) {
  final cleanText = text.replaceAll(RegExp(r'<[^>]*>'), ' ');
  final regExp = RegExp(r'https?://[^\s<>"'']+');
  final match = regExp.firstMatch(cleanText);
  if (match != null) {
    var url = match.group(0)!;
    while (url.endsWith('.') || url.endsWith(',') || url.endsWith(')') || url.endsWith('"') || url.endsWith("'") || url.endsWith('?')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }
  return text.trim();
}
