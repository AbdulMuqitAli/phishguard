import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../database/database_schema.dart';
import '../models/security_models.dart';
import '../controllers/auth_controller.dart';
import '../theme/app_theme.dart';

class ThreatReportsScreen extends StatefulWidget {
  const ThreatReportsScreen({super.key});

  @override
  State<ThreatReportsScreen> createState() => _ThreatReportsScreenState();
}

class _ThreatReportsScreenState extends State<ThreatReportsScreen> {
  final AuthController authController = Get.find<AuthController>();
  List<ThreatReportModel> reports = [];
  bool isLoading = true;

  final TextEditingController urlController = TextEditingController();
  final TextEditingController notesController = TextEditingController();
  String selectedCategory = 'Credential Harvesting';

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => isLoading = true);
    reports = await DatabaseSchema.getThreatReports();
    setState(() => isLoading = false);
  }

  void _showReportDialog() {
    urlController.clear();
    notesController.clear();
    selectedCategory = 'Credential Harvesting';

    Get.dialog(
      AlertDialog(
        title: const Text('Submit Phishing Threat'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlController,
              decoration: const InputDecoration(labelText: 'Suspicious URL'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              items: const [
                DropdownMenuItem(value: 'Credential Harvesting', child: Text('Credential Harvesting')),
                DropdownMenuItem(value: 'Fake Banking', child: Text('Fake Banking')),
                DropdownMenuItem(value: 'Malware Download', child: Text('Malware Download')),
                DropdownMenuItem(value: 'Scam / Lottery', child: Text('Scam / Lottery')),
              ],
              onChanged: (val) => setState(() => selectedCategory = val ?? 'Credential Harvesting'),
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(labelText: 'Notes / Context'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final url = urlController.text.trim();
              if (url.isEmpty) return;

              final uri = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
              final domain = uri?.host ?? url;

              final report = ThreatReportModel(
                userUid: authController.firebaseUser.value?.uid ?? 'local_user',
                url: url,
                domain: domain,
                category: selectedCategory,
                notes: notesController.text.trim(),
                moderationStatus: 'pending',
                syncStatus: 'pending',
                createdAt: DateTime.now().millisecondsSinceEpoch,
              );

              await DatabaseSchema.addThreatReport(report);
              Get.back();
              _loadReports();
              Get.snackbar('Submitted', 'Threat report submitted successfully for verification.');
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Threat Reports'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showReportDialog,
        icon: const Icon(Icons.report_gmailerrorred),
        label: const Text('Report Phish'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : reports.isEmpty
              ? const Center(child: Text('No community threat reports submitted yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final rep = reports[index];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.danger,
                          child: Icon(Icons.warning, color: Colors.white),
                        ),
                        title: Text(rep.domain, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${rep.category} • Status: ${rep.moderationStatus.toUpperCase()}\nURL: ${rep.url}'),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
    );
  }
}
