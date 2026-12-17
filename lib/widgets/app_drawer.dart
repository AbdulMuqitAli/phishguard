import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/route_names.dart';
import '../theme/app_theme.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _open(BuildContext context, String route) {
    Navigator.pop(context);
    Navigator.pushNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final AuthController authController = Get.find<AuthController>();

    return Drawer(
      backgroundColor: isDark ? AppColors.primaryBackground : AppColors.surfaceLight,
      child: Column(
        children: [
          // Drawer Header (Solid Styling - Zero Gradients)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.pureWhite,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  width: 1.5,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.accentOrange.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentOrange,
                          width: 1.5,
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/app_icon.webp',
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PhishGuard',
                            style: TextStyle(
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Threat Intelligence Platform',
                            style: TextStyle(
                              color: AppColors.accentOrange,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Obx(() {
                  final student = authController.currentStudent.value;
                  final user = authController.firebaseUser.value;
                  final name = student?.fullName.isNotEmpty == true
                      ? student!.fullName
                      : (user?.displayName ?? 'User');
                  final email = student?.email.isNotEmpty == true
                      ? student!.email
                      : (user?.email ?? 'user@analyzerpro.io');

                  final imagePath = authController.localProfileImagePath.value;
                  final bool hasLocalImage = imagePath.isNotEmpty && File(imagePath).existsSync();

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.accentOrange,
                          backgroundImage: hasLocalImage ? FileImage(File(imagePath)) : null,
                          child: !hasLocalImage
                              ? const Icon(Icons.person, size: 16, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                email,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          // Navigation Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _buildDrawerItem(
                  context,
                  icon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  onTap: () => _open(context, RouteNames.dashboard),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.radar_rounded,
                  label: 'Analyze Single Link',
                  onTap: () => _open(context, RouteNames.analyzeLink),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.view_headline_rounded,
                  label: 'Batch Analysis',
                  onTap: () => _open(context, RouteNames.analyzeBatch),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.history_rounded,
                  label: 'Single Link History',
                  onTap: () => _open(context, RouteNames.linkHistory),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.folder_copy_rounded,
                  label: 'Batch History',
                  onTap: () => _open(context, RouteNames.batchHistory),
                ),
                const Divider(),
                _buildDrawerItem(
                  context,
                  icon: Icons.person_outline_rounded,
                  label: 'Profile',
                  onTap: () => _open(context, RouteNames.profile),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.notifications_outlined,
                  label: 'Notifications',
                  onTap: () => _open(context, RouteNames.notifications),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onTap: () => _open(context, RouteNames.settings),
                ),
                _buildDrawerItem(
                  context,
                  icon: Icons.info_outline_rounded,
                  label: 'About',
                  onTap: () => _open(context, RouteNames.about),
                ),
              ],
            ),
          ),

          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
            title: const Text(
              'Logout',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: () {
              Navigator.pop(context);
              authController.logout();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
      BuildContext context, {
        required IconData icon,
        required String label,
        required VoidCallback onTap,
      }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.accentOrange),
      title: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      onTap: onTap,
    );
  }
}
