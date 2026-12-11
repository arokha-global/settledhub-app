import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/accommodation_model.dart';

/// Browse card (mirrors the website's accommodation browse card).
class AccommodationCard extends StatelessWidget {
  const AccommodationCard({super.key, required this.item, required this.onTap});

  final Accommodation item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badges = [
      if (item.propertyType != null) Formatters.label(item.propertyType),
      if (item.hasBillsIncluded) 'Bills included',
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: ListingImage(url: item.coverImage),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badges.isNotEmpty)
                    Wrap(spacing: 6, runSpacing: 6, children: badges.map((b) => _Badge(b)).toList()),
                  const SizedBox(height: 8),
                  Text(item.title, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (item.locationLabel.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.place_outlined, size: 16, color: context.colors.textTertiary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item.locationLabel,
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 4,
                    children: [
                      Text(
                        Formatters.perWeek(item.rentPerWeek),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.bedrooms != null) _Fact(Icons.bed_outlined, '${item.bedrooms}', 'bedrooms'),
                          if (item.bathrooms != null) _Fact(Icons.bathtub_outlined, '${item.bathrooms}', 'bathrooms'),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ListingImage extends StatelessWidget {
  const ListingImage({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: context.colors.primaryLight,
      child: Center(child: Icon(Icons.home_work_outlined, size: 40, color: context.colors.primary)),
    );
    if (url == null) return placeholder;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: BoxFit.cover,
      placeholder: (_, _) => ColoredBox(color: context.colors.surfaceMuted),
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: context.colors.primaryLight, borderRadius: BorderRadius.circular(999)),
    child: Text(
      text,
      style: TextStyle(color: context.colors.primary, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text, this.label);
  final IconData icon;
  final String text;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$text $label',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: context.colors.textSecondary),
          const SizedBox(width: 4),
          Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    ),
  );
}
