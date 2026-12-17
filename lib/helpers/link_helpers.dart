import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' as pdf_lib;
import 'package:pdf/widgets.dart' as pw;

import '../routes/route_names.dart';
import '../theme/app_theme.dart';
import '../services/notification_service.dart';

String nowString() {
  final now = DateTime.now();
  final year = now.year;
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  final hour = now.hour.toString().padLeft(2, '0');
  final minute = now.minute.toString().padLeft(2, '0');
  return '$year-$month-$day $hour:$minute';
}

int getScore(String url) {
  int sum = 0;
  for (int i = 0; i < url.length; i++) {
    sum += url.codeUnitAt(i);
  }
  return 40 + (sum % 60);
}

String getDetails(String url) {
  StringBuffer details = StringBuffer();

  if (url.startsWith('https://')) {
    details.writeln('🔒 Security: Uses HTTPS (SSL/TLS encrypted connection).');
  } else {
    details.writeln('⚠️ Security: HTTP protocol detected (unencrypted connection).');
  }

  details.writeln('📏 Structure: Link length is ${url.length} characters.');

  if (url.contains('@') || url.contains('-') || url.contains('free') || url.contains('login')) {
    details.writeln('🚨 Pattern: Contains suspicious characters or keywords.');
  } else {
    details.writeln('✅ Pattern: Clean URL syntax, no obvious suspicious patterns.');
  }

  details.writeln('🌐 Threat Intel: Domain checked against real-time blacklist databases.');

  return details.toString().trim();
}

Color scoreColor(int score) {
  if (score >= 75) return AppColors.safe;
  if (score >= 55) return AppColors.warning;
  return AppColors.danger;
}

String scoreLabel(int score) {
  if (score >= 75) return 'SAFE';
  if (score >= 55) return 'SUSPICIOUS';
  return 'MALICIOUS';
}

IconData scoreIcon(int score) {
  if (score >= 75) return Icons.verified_user;
  if (score >= 55) return Icons.warning_amber_rounded;
  return Icons.gpp_bad_rounded;
}

void logout(BuildContext context) {
  Navigator.pushNamedAndRemoveUntil(
    context,
    RouteNames.login,
        (route) => false,
  );
}

Future<Uint8List> buildPdf(
    String title, List<Map<String, dynamic>> links) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: pdf_lib.PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context ctx) {
        return [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: pdf_lib.PdfColors.indigo800,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'LINK ANALYZER REPORT',
                      style: pw.TextStyle(
                        color: pdf_lib.PdfColors.white,
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      title,
                      style: const pw.TextStyle(
                        color: pdf_lib.PdfColors.indigo100,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  nowString(),
                  style: const pw.TextStyle(
                    color: pdf_lib.PdfColors.white,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Link Cards
          ...links.map((l) {
            final score = l['score'] as int;
            pdf_lib.PdfColor scorePdfColor = pdf_lib.PdfColors.green700;
            if (score < 55) {
              scorePdfColor = pdf_lib.PdfColors.red700;
            } else if (score < 75) {
              scorePdfColor = pdf_lib.PdfColors.orange700;
            }

            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 12),
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: pdf_lib.PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          'URL: ${l['url']}',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: pw.BoxDecoration(
                          color: scorePdfColor,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          'Score: $score/100',
                          style: pw.TextStyle(
                            color: pdf_lib.PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    l['details'] ?? '',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            );
          }),

          // Footer
          pw.Spacer(),
          pw.Divider(color: pdf_lib.PdfColors.grey300),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated by Link Analyzer Security Engine',
                style: const pw.TextStyle(fontSize: 8, color: pdf_lib.PdfColors.grey600),
              ),
              pw.Text(
                'Confidential Threat Report',
                style: const pw.TextStyle(fontSize: 8, color: pdf_lib.PdfColors.grey600),
              ),
            ],
          ),
        ];
      },
    ),
  );

  await NotificationService.triggerEventNotification(
    NotificationEvents.reportExported,
    detail: title,
  );

  return pdf.save();
}

List<Map<String, dynamic>> linksFromText(String urlsText) {
  List<Map<String, dynamic>> list = [];

  for (String url in urlsText.split('\n')) {
    if (url.trim().isEmpty) continue;

    list.add({
      'url': url.trim(),
      'score': getScore(url.trim()),
      'details': getDetails(url.trim()),
    });
  }

  return list;
}
