import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/party.dart';
import '../data/party_controller.dart';
import '../widgets/party_role_badge.dart';

class PartyFormScreen extends StatefulWidget {
  const PartyFormScreen({super.key, this.party});
  final Party? party;

  @override
  State<PartyFormScreen> createState() => _PartyFormScreenState();
}

class _PartyFormScreenState extends State<PartyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _region = TextEditingController();
  final _riderId = TextEditingController();
  final _editingParty = Rxn<Party>();
  late final PartyController _controller;

  bool get _isEditing => widget.party != null;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<PartyController>();
    _name.text = widget.party?.name ?? '';
    _region.text = widget.party?.homeRegion ?? '';
    _editingParty.value = widget.party;
  }

  @override
  void dispose() {
    _name.dispose();
    _region.dispose();
    _riderId.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await _controller.createParty(
      name: _name.text.trim(),
      region: _region.text.trim(),
      invitedRiderId: _riderId.text.trim(),
    );
    if (ok && mounted) {
      Get.back<bool>(result: true);
      AppFeedback.showToast(
        'Party created',
        'Your rider has been invited.',
        success: true,
      );
    }
  }

  Future<void> _invite() async {
    final id = _riderId.text.trim();
    if (id.isEmpty) {
      AppFeedback.showToast(
        'Rider ID required',
        'Enter the rider ID to invite.',
      );
      return;
    }
    final ok = await _controller.invite(widget.party!.id, id);
    if (!mounted) return;
    if (ok) {
      _riderId.clear();
      await _reloadParty();
    }
  }

  Future<void> _reloadParty() async {
    final updated = await _controller.loadParty(widget.party!.id);
    if (mounted && updated != null) _editingParty.value = updated;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 18, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.arrow_back_ios_new, size: 19),
                  ),
                  Expanded(
                    child: Text(
                      _isEditing ? 'Manage Party' : 'Create Party',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Text(
                    _isEditing
                        ? 'Invite riders and manage who belongs to this group.'
                        : 'Create a reusable riding group and invite at least one rider.',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _FieldLabel(_isEditing ? 'Party Name' : 'Party Name'),
                  TextFormField(
                    controller: _name,
                    readOnly: _isEditing,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Sierra Riders Crew',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a party name'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  const _FieldLabel('Home Region'),
                  TextFormField(
                    controller: _region,
                    readOnly: _isEditing,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Northern California',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a home region'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  _FieldLabel(
                    _isEditing
                        ? 'Invite another rider'
                        : 'Invite at least one rider',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _riderId,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            hintText: 'Enter Rider ID (e.g. RDR-4120)',
                          ),
                          validator: _isEditing
                              ? null
                              : (value) => value == null || value.trim().isEmpty
                                    ? 'Invite one rider to create the party'
                                    : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_isEditing)
                        Obx(
                          () => FilledButton(
                            onPressed: _controller.isSaving.value
                                ? null
                                : _invite,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.lime,
                              foregroundColor: Colors.black,
                              minimumSize: const Size(70, 54),
                            ),
                            child: const Text('Invite'),
                          ),
                        ),
                    ],
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: 22),
                    Obx(() {
                      final party = _editingParty.value ?? widget.party!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Members',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              Text(
                                party.code,
                                style: const TextStyle(
                                  color: AppColors.lime,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...party.members.map(
                            (member) => _ManageMemberRow(
                              party: party,
                              member: member,
                              controller: _controller,
                              onChanged: _reloadParty,
                            ),
                          ),
                        ],
                      );
                    }),
                  ] else ...[
                    const SizedBox(height: 14),
                    const AppEmptyCard(
                      icon: Icons.info_outline,
                      title: 'Rider invite required',
                      message:
                          'The party will be created and an invite sent to the Rider ID above.',
                    ),
                  ],
                ],
              ),
            ),
            if (!_isEditing)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Obx(
                  () => AppPrimaryButton(
                    label: 'Create Party',
                    loading: _controller.isSaving.value,
                    onPressed: _submit,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _ManageMemberRow extends StatelessWidget {
  const _ManageMemberRow({
    required this.party,
    required this.member,
    required this.controller,
    required this.onChanged,
  });
  final Party party;
  final PartyMember member;
  final PartyController controller;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final isSelf = member.riderId == controller.currentRiderId;
    final canRemove = party.members.length > 2 && !isSelf;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.background,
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
            const Text('You', style: TextStyle(color: AppColors.muted))
          else ...[
            TextButton(
              onPressed: () async {
                final changed = await controller.changeRole(
                  party.id,
                  member.riderId,
                  member.isLeader ? 'member' : 'leader',
                );
                if (changed) await onChanged();
              },
              child: Text(member.isLeader ? 'Demote' : 'Promote'),
            ),
            IconButton(
              tooltip: canRemove
                  ? 'Remove rider'
                  : 'A party needs at least two members',
              onPressed: canRemove
                  ? () async {
                      final removed = await controller.removeMember(
                        party.id,
                        member.riderId,
                      );
                      if (removed) await onChanged();
                    }
                  : null,
              icon: Icon(
                Icons.person_remove_outlined,
                size: 19,
                color: canRemove ? Colors.redAccent : AppColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.muted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
