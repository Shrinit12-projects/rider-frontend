import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth.dart';
import '../bikes/screens/my_bikes_screen.dart';
import '../invites/screens/invites_screen.dart';
import 'yet_to_conquer_screen.dart';
import '../welcome/welcome_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.email,
    this.accessToken,
    this.fullName,
  });

  final String email;
  final String? accessToken;
  final String? fullName;

  String get _displayName {
    final name = (fullNameFromAccessToken(accessToken) ?? fullName)?.trim();
    if (name != null && name.isNotEmpty) return name;
    final localPart = email.split('@').first.trim();
    if (localPart.isEmpty) return 'Rider';
    return localPart[0].toUpperCase() + localPart.substring(1);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Profile',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x2221C786),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.circle,
                            size: 12,
                            color: Color(0xFF21C786),
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Online',
                            style: TextStyle(
                              color: Color(0xFF21C786),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.background,
                          border: Border.all(color: AppColors.lime, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.person,
                          size: 38,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _displayName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Bike details not added',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 18),
                      const Divider(color: AppColors.outline, height: 1),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          Expanded(
                            child: _ProfileStat(value: '0', label: 'Trips'),
                          ),
                          Expanded(
                            child: _ProfileStat(
                              value: '0 km',
                              label: 'Distance',
                            ),
                          ),
                          Expanded(
                            child: _ProfileStat(value: '0', label: 'Party'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Column(
                    children: [
                      _ProfileMenuTile(
                        icon: Icons.motorcycle,
                        title: 'My Bikes',
                        onTap: () => Get.to(
                          () => const MyBikesScreen(),
                          transition: Transition.rightToLeft,
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.explore_outlined,
                        title: 'Yet To Conquer',
                        onTap: () => Get.to(
                          () => const YetToConquerScreen(),
                          transition: Transition.rightToLeft,
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.mail_outline,
                        title: 'Ride & Party Invites',
                        onTap: () => Get.to(
                          () => const InvitesScreen(),
                          transition: Transition.rightToLeft,
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.bluetooth,
                        title: 'Offline Maps & Mesh',
                        iconColor: const Color(0xFF39B8FF),
                        onTap: () => AppFeedback.showMessage(
                          context,
                          'Offline maps are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.health_and_safety_outlined,
                        title: 'Safety & Emergency Contacts',
                        iconColor: const Color(0xFFFF8048),
                        onTap: () => AppFeedback.showMessage(
                          context,
                          'Safety settings are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.tune,
                        title: 'App Preferences & Units',
                        iconColor: AppColors.muted,
                        onTap: () => AppFeedback.showMessage(
                          context,
                          'App preferences are coming soon.',
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.logout,
                        title: 'Logout',
                        iconColor: const Color(0xFFFF5364),
                        titleColor: const Color(0xFFFF5364),
                        showDivider: false,
                        onTap: () async {
                          await Get.find<AuthController>().clearSession();
                          Get.offAll(
                            () => const WelcomeScreen(),
                            transition: Transition.fadeIn,
                          );
                          AppFeedback.showToast(
                            'Logged out',
                            'You have been signed out.',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
    ],
  );
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor = AppColors.lime,
    this.titleColor = Colors.white,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color iconColor;
  final Color titleColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: titleColor, size: 22),
              ],
            ),
          ),
        ),
      ),
      if (showDivider) const Divider(height: 1, color: AppColors.outline),
    ],
  );
}
