import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class PartyRoleBadge extends StatelessWidget {
  const PartyRoleBadge({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0x33278000),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.lime,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
