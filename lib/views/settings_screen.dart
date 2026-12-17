import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../database/db_helper.dart';
import '../helpers/link_helpers.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../services/sync_service.dart';
import '../services/notification_service.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LocalAuthentication localAuth = LocalAuthentication();
  bool biometricEnabled = false;

  Future<void> _toggleBiometrics(bool val) async {
    if (val) {
      try {
        bool authenticated = await localAuth.authenticate(
          localizedReason: 'Authenticate to enable biometric app lock',
          options: const AuthenticationOptions(biometricOnly: true),
        );
        if (authenticated) {
          setState(() => biometricEnabled = true);
          showMsg('Biometric lock enabled.');
        }
      } catch (e) {
        showMsg('Biometric error: $e');
      }
    } else {
      setState(() => biometricEnabled = false);
      showMsg('Biometric lock disabled.');
    }
  }

  void showMsg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void _confirmDeleteHistory() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Single History?'),
        content: const Text('Are you sure you want to clear all single link analysis records?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await DBHelper.deleteHistory();
              showMsg('All single link history cleared');
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteReports() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Batch Reports?'),
        content: const Text('Are you sure you want to clear all batch report records?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await DBHelper.deleteReports();
              showMsg('All batch report history cleared');
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteNotifications() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Notifications?'),
        content: const Text('Are you sure you want to clear all security notification history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await NotificationService.clearAllNotifications();
              showMsg('All notification history cleared');
            },
            child: const Text('Clear', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      title: 'Settings',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Section Title
          _buildSectionTitle('APPEARANCE & THEME'),

          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: SwitchListTile(
              secondary: Icon(
                isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                color: AppColors.accentOrange,
              ),
              title: const Text(
                'Dark Mode',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Toggle app dark theme styling'),
              value: isDark,
              activeThumbColor: AppColors.accentOrange,
              onChanged: (value) {
                themeModeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
              },
            ),
          ),

          const SizedBox(height: 24),

          // Section Title
          _buildSectionTitle('DATA & STORAGE MANAGEMENT'),

          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded, color: AppColors.warning),
                  title: const Text('Delete Single Link History'),
                  subtitle: const Text('Clear all saved single link scans'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _confirmDeleteHistory,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded, color: AppColors.warning),
                  title: const Text('Delete Batch Reports'),
                  subtitle: const Text('Clear all saved batch analysis scans'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _confirmDeleteReports,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_off_rounded, color: AppColors.warning),
                  title: const Text('Clear Notification History'),
                  subtitle: const Text('Clear all saved security notifications'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _confirmDeleteNotifications,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Section Title
          _buildSectionTitle('ACCOUNT & SECURITY'),

          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded, color: AppColors.accentOrange),
                  title: const Text('Biometric App Lock', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Secure app access with fingerprint/face ID'),
                  value: biometricEnabled,
                  activeThumbColor: AppColors.accentOrange,
                  onChanged: _toggleBiometrics,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.sync_rounded, color: AppColors.secondary),
                  title: const Text('Sync Offline Queue to Cloud'),
                  subtitle: const Text('Manually trigger offline-first Firestore sync'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final auth = Get.find<AuthController>();
                    final uid = auth.firebaseUser.value?.uid ?? 'local_user';
                    await SyncService.processSyncQueue(uid);
                    showMsg('Offline sync queue processed successfully.');
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.accentOrange),
                  title: const Text('Logout Session'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => logout(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: AppColors.danger),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.danger),
                  onTap: () => logout(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
