import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../accommodation/presentation/widgets/accommodation_card.dart';
import '../../data/models/event_model.dart';

/// Row card for an event: banner, date and time, title, place, price.
class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, required this.onTap});

  final EventItem event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 96,
              height: 128,
              child: event.bannerImage == null
                  ? ColoredBox(
                      color: context.colors.primaryLight,
                      child: Center(child: Icon(Icons.event_outlined, size: 32, color: context.colors.primary)),
                    )
                  : ListingImage(url: event.bannerImage),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (event.category != null)
                      Text(
                        event.categoryLabel.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(color: context.colors.primary, letterSpacing: 0.6),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      event.whenLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFFB4891F),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(event.title, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (event.whereLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        event.whereLabel,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(event.priceLabel, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
