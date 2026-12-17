import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/party.dart';
import '../data/party_controller.dart';
import '../widgets/party_role_badge.dart';
import 'party_detail_screen.dart';
import 'party_form_screen.dart';

class MyPartiesScreen extends StatefulWidget {
  const MyPartiesScreen({super.key});

  @override
  State<MyPartiesScreen> createState() => _MyPartiesScreenState();
}

class _MyPartiesScreenState extends State<MyPartiesScreen> {
  late final PartyController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<PartyController>();
    _controller.loadParties();
  }

  Future<void> _openCreate() async {
    final created = await Get.to<bool>(
      () => const PartyFormScreen(),
      transition: Transition.rightToLeft,
    );
    if (created == true) await _controller.loadParties();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: Get.back,
                  icon: const Icon(Icons.arrow_back_ios_new, size: 19),
                ),
                const Expanded(
                  child: Text(
                    'My Parties',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _openCreate,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: Colors.black,
                  ),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('New'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Obx(() {
                if (_controller.isLoading.value &&
                    _controller.parties.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.lime),
                  );
                }
                if (_controller.parties.isEmpty) {
                  return RefreshIndicator(
                    color: AppColors.lime,
                    onRefresh: _controller.loadParties,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 100),
                        AppEmptyCard(
                          icon: Icons.groups_outlined,
                          title: 'No riding parties yet',
                          message:
                              'Create a group, invite a rider, and plan rides together.',
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.lime,
                  onRefresh: _controller.loadParties,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: _controller.parties.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _PartyCard(
                      party: _controller.parties[index],
                      controller: _controller,
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PartyCard extends StatelessWidget {
  const _PartyCard({required this.party, required this.controller});
  final Party party;
  final PartyController controller;

  @override
  Widget build(BuildContext context) {
    final isLeader = party.members.any(
      (member) =>
          member.riderId == controller.currentRiderId && member.isLeader,
    );
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Get.to(
          () => PartyDetailScreen(partyId: party.id),
          transition: Transition.rightToLeft,
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0x223E9B42),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.groups, color: AppColors.lime),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      party.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${party.members.length} members · Code ${party.code}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isLeader)
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: const PartyRoleBadge(label: 'Leader'),
                ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
