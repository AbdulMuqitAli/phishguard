import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../database/database_schema.dart';
import '../models/security_models.dart';
import '../controllers/auth_controller.dart';
import '../theme/app_theme.dart';

class DomainRulesScreen extends StatefulWidget {
  const DomainRulesScreen({super.key});

  @override
  State<DomainRulesScreen> createState() => _DomainRulesScreenState();
}

class _DomainRulesScreenState extends State<DomainRulesScreen> {
  final AuthController authController = Get.find<AuthController>();
  List<DomainRuleModel> rules = [];
  bool isLoading = true;

  final TextEditingController domainController = TextEditingController();
  final TextEditingController reasonController = TextEditingController();
  String selectedType = 'whitelist';

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() => isLoading = true);
    rules = await DatabaseSchema.getDomainRules();
    setState(() => isLoading = false);
  }

  void _showAddRuleDialog() {
    domainController.clear();
    reasonController.clear();
    selectedType = 'whitelist';

    Get.dialog(
      AlertDialog(
        title: const Text('Add Domain Rule'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: domainController,
              decoration: const InputDecoration(labelText: 'Domain (e.g., trusted-site.com)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedType,
              items: const [
                DropdownMenuItem(value: 'whitelist', child: Text('Whitelist (Trusted)')),
                DropdownMenuItem(value: 'blacklist', child: Text('Blacklist (Blocked)')),
              ],
              onChanged: (val) => setState(() => selectedType = val ?? 'whitelist'),
              decoration: const InputDecoration(labelText: 'Rule Type'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(labelText: 'Reason / Notes'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (domainController.text.trim().isEmpty) return;
              final rule = DomainRuleModel(
                userUid: authController.firebaseUser.value?.uid ?? 'local_user',
                domain: domainController.text.trim(),
                ruleType: selectedType,
                reason: reasonController.text.trim(),
                syncStatus: 'pending',
                createdAt: DateTime.now().millisecondsSinceEpoch,
              );
              await DatabaseSchema.addDomainRule(rule);
              Get.back();
              _loadRules();
              Get.snackbar('Success', 'Domain rule saved successfully.');
            },
            child: const Text('Save Rule'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Personal Whitelist & Blacklist'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddRuleDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Rule'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : rules.isEmpty
              ? const Center(child: Text('No domain rules configured yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: rules.length,
                  itemBuilder: (context, index) {
                    final r = rules[index];
                    final isWhitelist = r.ruleType == 'whitelist';
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isWhitelist ? AppColors.safe.withValues(alpha: 0.2) : AppColors.danger.withValues(alpha: 0.2),
                          child: Icon(
                            isWhitelist ? Icons.verified_user : Icons.block,
                            color: isWhitelist ? AppColors.safe : AppColors.danger,
                          ),
                        ),
                        title: Text(r.domain, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${r.ruleType.toUpperCase()} • ${r.reason.isEmpty ? "No reason specified" : r.reason}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () async {
                            if (r.id != null) {
                              await DatabaseSchema.deleteDomainRule(r.id!);
                              _loadRules();
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
