import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../helpers/link_helpers.dart';
import '../widgets/app_scaffold.dart';

class BatchPdfReportScreen extends StatelessWidget {
  final Map<String, dynamic> batch;

  const BatchPdfReportScreen({
    super.key,
    required this.batch,
  });

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Batch PDF Security Report',
      body: PdfPreview(
        build: (format) {
          return buildPdf(
            'Batch URL Threat Analysis Report',
            linksFromText(batch['urls']),
          );
        },
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        loadingWidget: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}
