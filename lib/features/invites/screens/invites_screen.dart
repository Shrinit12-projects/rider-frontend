import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/invite.dart';
import '../data/invite_controller.dart';

class InvitesScreen extends StatefulWidget {
  const InvitesScreen({super.key});

  @override
  State<InvitesScreen> createState() => _InvitesScreenState();
}

class _InvitesScreenState extends State<InvitesScreen> {
  late final InviteController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<InviteController>();
    _controller.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Obx(() {
        final isReceived =
            _controller.direction.value == InviteDirection.received;
        final invites = _controller.visibleInvites;
        final counts = isReceived
            ? _controller.receivedCounts.value
            : _controller.sentCounts.value;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 18, 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.arrow_back_ios_new, size: 19),
                  ),
                  const Expanded(
                    child: Text(
                      'Invites',
                      style: TextStyle(
                        fontSize: 18,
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
                      color: const Color(0x33278000),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isReceived
                          ? '${_controller.pendingCount} Pending'
                          : '${counts.pending} Pending',
                      style: const TextStyle(
                        color: AppColors.lime,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _SegmentedChoice<InviteDirection>(
                values: InviteDirection.values,
                selected: _controller.direction.value,
                labels: const ['Received', 'Sent'],
                onSelected: (value) {
                  _controller.direction.value = value;
                  _controller.typeFilter.value = InviteTypeFilter.all;
                },
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _SegmentedChoice<InviteTypeFilter>(
                values: InviteTypeFilter.values,
                selected: _controller.typeFilter.value,
                labels: [
                  'All (${counts.all})',
                  'Rides (${counts.rides})',
                  'Parties (${counts.parties})',
                ],
                onSelected: (value) => _controller.typeFilter.value = value,
                selectedColor: AppColors.lime,
                foregroundSelected: Colors.black,
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _controller.isLoading.value && invites.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.lime),
                    )
                  : RefreshIndicator(
                      color: AppColors.lime,
                      onRefresh: _controller.load,
                      child: invites.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                const SizedBox(height: 100),
                                AppEmptyCard(
                                  icon: isReceived
                                      ? Icons.mark_email_read_outlined
                                      : Icons.outgoing_mail,
                                  title: isReceived
                                      ? 'No pending invites'
                                      : 'No sent invites',
                                  message: isReceived
                                      ? 'New ride and party invites will show up here.'
                                      : 'Invites you send will appear here with their status.',
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                              itemCount: invites.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) => _InviteCard(
                                invite: invites[index],
                                direction: _controller.direction.value,
                                controller: _controller,
                              ),
                            ),
                    ),
            ),
          ],
        );
      }),
    ),
  );
}

class _SegmentedChoice<T> extends StatelessWidget {
  const _SegmentedChoice({
    required this.values,
    required this.selected,
    required this.labels,
    required this.onSelected,
    this.selectedColor = AppColors.surface,
    this.foregroundSelected = Colors.white,
  });

  final List<T> values;
  final T selected;
  final List<String> labels;
  final ValueChanged<T> onSelected;
  final Color selectedColor;
  final Color foregroundSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: AppColors.outline),
    ),
    child: Row(
      children: [
        for (var index = 0; index < values.length; index++)
          Expanded(
            child: GestureDetector(
              onTap: () => onSelected(values[index]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected == values[index]
                      ? selectedColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  labels[index],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected == values[index]
                        ? foregroundSelected
                        : AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.invite,
    required this.direction,
    required this.controller,
  });

  final RidePartyInvite invite;
  final InviteDirection direction;
  final InviteController controller;

  @override
  Widget build(BuildContext context) {
    final isReceived = direction == InviteDirection.received;
    final pending = invite.status.toLowerCase() == 'pending';
    final details = invite.isParty ? invite.party : null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isReceived && pending
              ? AppColors.lime.withValues(alpha: .42)
              : AppColors.outline,
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: invite.isParty
                      ? const Color(0x2239B8FF)
                      : const Color(0x223E9B42),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  invite.isParty ? Icons.groups : Icons.motorcycle,
                  color: invite.isParty
                      ? const Color(0xFF39B8FF)
                      : AppColors.lime,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => _showDetails(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invite.heading,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          _InviteBadge(
                            label: isReceived
                                ? invite.isParty
                                      ? 'Party Invite'
                                      : 'Ride Invite'
                                : invite.status,
                            party: invite.isParty,
                            status: !isReceived,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isReceived
                            ? 'Invited by ${invite.senderName} · ${_dateLabel(invite.createdAt)}'
                            : 'Sent to ${invite.recipientName} · ${_dateLabel(invite.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                      if (invite.ride != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          '${_rideDateLabel(invite.ride!.date)}${invite.ride!.startTime.isEmpty ? '' : ' · ${invite.ride!.startTime}'}${invite.ride!.totalKm == null ? '' : ' · ${invite.ride!.totalKm!.toStringAsFixed(0)} km'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                        if (invite.ride!.startPlace.isNotEmpty ||
                            invite.ride!.destination.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${invite.ride!.startPlace} → ${invite.ride!.destination}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                      if (details != null && details['party_code'] != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Code ${details['party_code']} · ${details['total_riders'] ?? ''} riders',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      if (invite.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          invite.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (isReceived)
                IconButton(
                  tooltip: 'Invite details',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showDetails(context),
                  icon: const Icon(
                    Icons.open_in_new,
                    color: AppColors.muted,
                    size: 17,
                  ),
                ),
            ],
          ),
          if (isReceived && pending) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.outline),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppSecondaryButton(
                    label: 'Decline',
                    onPressed: () => controller.respond(invite, accept: false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppPrimaryButton(
                    label: invite.isParty ? 'Accept Party' : 'Accept Ride',
                    onPressed: () => controller.respond(invite, accept: true),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showDetails(BuildContext context) {
    Get.dialog<void>(
      Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.outline),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .82,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _InviteBadge(
                        label: invite.isParty ? 'Party Invite' : 'Ride Invite',
                        party: invite.isParty,
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Text(
                    invite.heading,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Invited by ${invite.senderName} · ${_dateLabel(invite.createdAt)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  if (invite.ride != null) ...[
                    const SizedBox(height: 14),
                    _DetailLine(
                      label: 'Date',
                      value: _rideDateLabel(invite.ride!.date),
                    ),
                    _DetailLine(
                      label: 'Start time',
                      value: invite.ride!.startTime.isEmpty
                          ? 'Not provided'
                          : invite.ride!.startTime,
                    ),
                    _DetailLine(
                      label: 'Distance',
                      value: invite.ride!.totalKm == null
                          ? 'Not provided'
                          : '${invite.ride!.totalKm!.toStringAsFixed(0)} km',
                    ),
                    if (invite.ride!.startPlace.isNotEmpty ||
                        invite.ride!.destination.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Route',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${invite.ride!.startPlace} → ${invite.ride!.destination}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  if (invite.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(invite.description),
                    ),
                  ],
                  if (invite.party != null) ...[
                    const SizedBox(height: 12),
                    _DetailLine(
                      label: 'Party Code',
                      value: invite.party!['party_code']?.toString() ?? '—',
                    ),
                    _DetailLine(
                      label: 'Riders',
                      value: invite.party!['total_riders']?.toString() ?? '—',
                    ),
                  ],
                  if (direction == InviteDirection.received &&
                      invite.status.toLowerCase() == 'pending') ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: AppSecondaryButton(
                            label: 'Decline',
                            onPressed: () =>
                                _respondAndClose(context, accept: false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppPrimaryButton(
                            label: invite.isParty
                                ? 'Accept Party'
                                : 'Accept Ride',
                            onPressed: () =>
                                _respondAndClose(context, accept: true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _respondAndClose(
    BuildContext context, {
    required bool accept,
  }) async {
    final updated = await controller.respond(invite, accept: accept);
    if (updated && context.mounted) Navigator.of(context).maybePop();
  }
}

class _InviteBadge extends StatelessWidget {
  const _InviteBadge({
    required this.label,
    required this.party,
    this.status = false,
  });
  final String label;
  final bool party;
  final bool status;

  @override
  Widget build(BuildContext context) {
    final color = status
        ? label.toLowerCase() == 'pending'
              ? const Color(0xFFFFC247)
              : const Color(0xFF21C786)
        : party
        ? const Color(0xFF39B8FF)
        : AppColors.lime;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: AppColors.muted)),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

String _dateLabel(DateTime? date) {
  if (date == null) return 'recently';
  final local = date.toLocal();
  final now = DateTime.now();
  final difference = now.difference(local);
  if (difference.inMinutes < 1) return 'just now';
  if (difference.inHours < 1) return '${difference.inMinutes}m ago';
  if (difference.inDays < 1) return '${difference.inHours}h ago';
  if (difference.inDays == 1) return 'Yesterday';
  return '${local.day}/${local.month}/${local.year}';
}

String _rideDateLabel(DateTime? date) {
  if (date == null) return 'Date not provided';
  final local = date.toLocal();
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[local.weekday - 1]}, ${months[local.month - 1]} ${local.day}';
}
