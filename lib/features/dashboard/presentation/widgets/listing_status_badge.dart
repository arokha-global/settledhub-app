import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/models/dashboard_models.dart';

/// Status pill with the website's status colour pairs (--status-* in globals.css).
class ListingStatusBadge extends StatelessWidget {
  const ListingStatusBadge({super.key, required this.group, required this.label});

  final ListingStatusGroup? group;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fg, bg) = switch (group) {
      ListingStatusGroup.active => (c.success, c.successLight),
      ListingStatusGroup.pending => (c.warning, c.warningLight),
      ListingStatusGroup.rejected => (c.error, c.errorLight),
      _ => (c.textTertiary, c.surfaceMuted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}
