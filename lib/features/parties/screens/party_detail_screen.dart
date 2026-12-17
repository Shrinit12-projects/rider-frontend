import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/party.dart';
import '../data/party_controller.dart';
import 'party_form_screen.dart';
import '../widgets/party_role_badge.dart';

class PartyDetailScreen extends StatefulWidget {
  const PartyDetailScreen({super.key, required this.partyId});
  final String partyId;

  @override
  State<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends State<PartyDetailScreen> {
  late final PartyController _controller;
  final _party = Rxn<Party>();
  final _loading = true.obs;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<PartyController>();
    _load();
  }

  Future<void> _load() async {
    _loading.value = true;
    _party.value = await _controller.loadParty(widget.partyId);
    _loading.value = false;
  }

  bool _isLeader(Party party) => party.members.any(
    (member) => member.riderId == _controller.currentRiderId && member.isLeader,
  );

  Future<void> _confirmAction(
    String title,
    String message,
    Future<bool> Function() action, {
    bool popOnSuccess = false,
  }) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    if (await action()) {
      if (popOnSuccess) {
        Get.back<bool>(result: true);
      } else {
        await _load();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Obx(() {
        if (_loading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.lime),
          );
        }
        final party = _party.value;
        if (party == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Party details are unavailable.'),
                  const SizedBox(height: 12),
                  TextButton(onPressed: _load, child: const Text('Try again')),
                ],
              ),
            ),
          );
        }
        final leader = _isLeader(party);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 18, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.arrow_back_ios_new, size: 19),
                  ),
                  const Expanded(
                    child: Center(child: PartyRoleBadge(label: 'Party Group')),
                  ),
                  if (leader)
                    TextButton.icon(
                      onPressed: () async {
                        await Get.to<bool>(
                          () => PartyFormScreen(party: party),
                          transition: Transition.rightToLeft,
                        );
                        await _load();
                      },
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                    )
                  else
                    const SizedBox(width: 56),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.lime,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            party.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (party.homeRegion.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              party.homeRegion,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Party Invite Code',
                                        style: TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                      SelectableText(
                                        party.code,
                                        style: const TextStyle(
                                          color: AppColors.lime,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copy invite code',
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: party.code),
                                    );
                                    AppFeedback.showToast(
                                      'Invite code copied',
                                      party.code,
                                      success: true,
                                    );
                                  },
                                  icon: const Icon(Icons.copy, size: 18),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Members (${party.members.length})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (leader)
                          TextButton.icon(
                            onPressed: () async {
                              await Get.to<bool>(
                                () => PartyFormScreen(party: party),
                                transition: Transition.rightToLeft,
                              );
                              await _load();
                            },
                            icon: const Icon(Icons.person_add_alt_1, size: 16),
                            label: const Text('Invite Rider'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...party.members.map(
                      (member) => _PartyMemberRow(
                        party: party,
                        member: member,
                        isLeader: leader,
                        controller: _controller,
                        onChanged: _load,
                      ),
                    ),
                    if (!leader)
                      Padding(
                        padding: const EdgeInsets.only(top: 22),
                        child: AppSecondaryButton(
                          label: 'Leave Party',
                          icon: Icons.logout,
                          onPressed: party.members.length > 2
                              ? () => _confirmAction(
                                  'Leave party?',
                                  'You will need a new invite to join again.',
                                  () => _controller.leave(party.id),
                                  popOnSuccess: true,
                                )
                              : () => AppFeedback.showToast(
                                  'Cannot leave party',
                                  'A party must have at least two members.',
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppPrimaryButton(
                    label: 'Create Ride with Party',
                    icon: Icons.add_road,
                    onPressed: () => AppFeedback.showMessage(
                      context,
                      'Ride creation is coming soon.',
                    ),
                  ),
                  if (leader)
                    TextButton(
                      onPressed: () => _confirmAction(
                        'Delete party?',
                        'This will permanently delete ${party.name}.',
                        () => _controller.deleteParty(party.id),
                        popOnSuccess: true,
                      ),
                      child: const Text(
                        'Delete Party',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    ),
  );
}

class _PartyMemberRow extends StatelessWidget {
  const _PartyMemberRow({
    required this.party,
    required this.member,
    required this.isLeader,
    required this.controller,
    required this.onChanged,
  });
  final Party party;
  final PartyMember member;
  final bool isLeader;
  final PartyController controller;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final isSelf = member.riderId == controller.currentRiderId;
    final canRemove = party.members.length > 2 && !isSelf;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.surface,
            child: Text(
              member.name.isEmpty ? '?' : member.name[0].toUpperCase(),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (member.isLeader) ...[
                      const SizedBox(width: 5),
                      const PartyRoleBadge(label: 'Leader'),
                    ],
                  ],
                ),
                Text(
                  '${member.riderId} · ${member.status}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          if (isSelf)
            Text(
              isLeader ? 'Leader' : 'You',
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            )
          else if (isLeader)
            IconButton(
              tooltip: canRemove ? 'Remove rider' : 'Keep at least two members',
              onPressed: canRemove
                  ? () async {
                      final confirmed = await Get.dialog<bool>(
                        AlertDialog(
                          title: const Text('Remove rider?'),
                          content: Text(
                            'Remove ${member.name} from the party?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: Get.back,
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Get.back<bool>(result: true),
                              child: const Text('Remove'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true &&
                          await controller.removeMember(
                            party.id,
                            member.riderId,
                          )) {
                        await onChanged();
                      }
                    }
                  : null,
              icon: const Icon(
                Icons.person_remove_alt_1,
                color: Colors.redAccent,
                size: 19,
              ),
            )
          else
            const Text(
              'Member',
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
        ],
      ),
    );
  }
}
