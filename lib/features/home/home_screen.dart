import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth.dart';
import '../profile/profile_screen.dart';
import '../parties/screens/my_parties_screen.dart';
import '../invites/data/invite_controller.dart';
import '../invites/screens/invites_screen.dart';
import '../map/map_screen.dart';
import '../bookmarks/bookmark_screens.dart';
import '../profile/yet_to_conquer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.email,
    this.accessToken,
    this.fullName,
  });

  final String email;
  final String? accessToken;
  final String? fullName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final InviteController _inviteController;

  @override
  void initState() {
    super.initState();
    _inviteController = Get.find<InviteController>();
    _inviteController.loadReceived();
  }

  String get _displayName {
    final nameFromToken = fullNameFromAccessToken(widget.accessToken);
    final resolvedName = (nameFromToken ?? widget.fullName)?.trim();
    if (resolvedName != null && resolvedName.isNotEmpty) return resolvedName;
    final name = widget.email.split('@').first.trim();
    if (name.isEmpty) return 'Rider';
    final first = name.split(RegExp(r'[._-]')).first;
    return '${first[0].toUpperCase()}${first.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _openProfile(),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surface,
                            border: Border.all(color: AppColors.outline),
                          ),
                          child: const Icon(
                            Icons.person,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hey $_displayName',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text(
                              'Ready for your next ride?',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _OnlinePill(),
                      const SizedBox(width: 8),
                      Obx(
                        () => _MailButton(
                          count: _inviteController.pendingCount,
                          onTap: () async {
                            await Get.to(
                              () => const InvitesScreen(),
                              transition: Transition.rightToLeft,
                            );
                            await _inviteController.loadReceived();
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      _RoundIconButton(
                        icon: Icons.notifications_none,
                        onTap: () => AppFeedback.showMessage(
                          context,
                          'Notifications are coming soon.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _HomeActionButton(
                    primary: true,
                    icon: Icons.add_road,
                    label: 'Start a New Ride',
                    onTap: () => AppFeedback.showMessage(
                      context,
                      'Ride creation is coming soon.',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _HomeActionButton(
                    icon: Icons.groups,
                    label: 'My Parties & Invite Code',
                    onTap: () => Get.to(
                      () => const MyPartiesScreen(),
                      transition: Transition.rightToLeft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: _HomeActionButton(
                      icon: Icons.flag_outlined,
                      label: 'Conquer',
                      onTap: () => Get.to(
                        () => const YetToConquerScreen(),
                        transition: Transition.rightToLeft,
                      ),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _HomeActionButton(
                      icon: Icons.bookmark_border,
                      label: 'Saved Places',
                      onTap: () => Get.to(
                        () => const BookmarkListScreen(),
                        transition: Transition.rightToLeft,
                      ),
                    )),
                  ]),
                  const SizedBox(height: 26),
                  const Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Total Distance',
                          value: '0 km',
                          icon: Icons.speed,
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: _StatCard(
                          label: 'Total Rides',
                          value: '0',
                          icon: Icons.motorcycle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 27),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Active Ride',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => AppFeedback.showMessage(
                          context,
                          'Your active rides will appear here.',
                        ),
                        child: const Text('See all'),
                      ),
                    ],
                  ),
                  const AppEmptyCard(
                    icon: Icons.route_outlined,
                    title: 'No active ride',
                    message:
                        'Start a ride with your crew and it will show up here.',
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'Upcoming & Recent',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  const AppEmptyCard(
                    icon: Icons.event_note_outlined,
                    title: 'No rides yet',
                    message:
                        'Your upcoming and completed rides will appear here.',
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _HomeNavigationBar(onProfileTap: _openProfile),
    );
  }

  void _openProfile() {
    Get.to(
      () => ProfileScreen(
        email: widget.email,
        accessToken: widget.accessToken,
        fullName: widget.fullName,
      ),
      transition: Transition.rightToLeft,
    );
  }
}

class _MailButton extends StatelessWidget {
  const _MailButton({required this.onTap, required this.count});

  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 42,
    height: 42,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: _RoundIconButton(icon: Icons.mail_outline, onTap: onTap),
        ),
        if (count > 0)
          Positioned(
            top: -3,
            right: -2,
            child: Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
              ),
              child: Text(
                count > 9 ? '9+' : '$count',
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _OnlinePill extends StatelessWidget {
  const _OnlinePill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.outline),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.wifi, size: 14, color: AppColors.lime),
        SizedBox(width: 5),
        Text(
          'Online',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: const CircleBorder(side: BorderSide(color: AppColors.outline)),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20)),
    ),
  );
}

class _HomeActionButton extends StatelessWidget {
  const _HomeActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Material(
    color: primary ? AppColors.lime : AppColors.surface,
    borderRadius: BorderRadius.circular(28),
    child: InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: primary ? Colors.black : AppColors.lime,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: primary ? Colors.black : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward,
                size: 18,
                color: primary ? Colors.black : AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.outline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ),
            Icon(icon, size: 15, color: AppColors.lime),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _HomeNavigationBar extends StatelessWidget {
  const _HomeNavigationBar({required this.onProfileTap});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.outline)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 58,
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home,
              label: 'Home',
              selected: true,
              onTap: () {},
            ),
            _NavItem(
              icon: Icons.route_outlined,
              label: 'Trips',
              onTap: () =>
                  AppFeedback.showMessage(context, 'Trips are coming soon.'),
            ),
            _NavItem(
              icon: Icons.map_outlined,
              label: 'Map',
              onTap: () => Get.to(
                () => const MapScreen(),
                transition: Transition.rightToLeft,
              ),
            ),
            _NavItem(
              icon: Icons.person_outline,
              label: 'Profile',
              onTap: onProfileTap,
            ),
          ],
        ),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 20,
            color: selected ? AppColors.lime : AppColors.muted,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.lime : AppColors.muted,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}
