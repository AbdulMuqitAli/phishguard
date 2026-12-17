import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../helpers/link_helpers.dart';
import '../widgets/app_scaffold.dart';

class PdfReportScreen extends StatelessWidget {
  final Map<String, dynamic> link;

  const PdfReportScreen({
    super.key,
    required this.link,
  });

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'PDF Security Report',
      body: PdfPreview(
        build: (format) => buildPdf('Single Link Threat Analysis', [link]),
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
