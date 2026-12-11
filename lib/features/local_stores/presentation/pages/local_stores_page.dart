import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../../shared/widgets/paged_browse_view.dart';
import '../../../accommodation/presentation/widgets/accommodation_card.dart';
import '../../data/models/local_store.dart';
import '../cubit/local_stores_cubit.dart';

/// Local stores (website: /local-stores). Public.
class LocalStoresPage extends StatelessWidget {
  const LocalStoresPage({super.key, this.cubit});

  final LocalStoresCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PagedListCubit<LocalStore, StoreFilters>>(
      create: (_) => (cubit ?? LocalStoresCubit())..load(),
      child: Builder(
        builder: (context) {
          final c = context.read<PagedListCubit<LocalStore, StoreFilters>>() as LocalStoresCubit;
          return Scaffold(
            appBar: AppBar(title: const Text('Local Stores')),
            body: PagedBrowseView<LocalStore, StoreFilters>(
              searchHint: 'Search stores by name or category…',
              onSearch: c.search,
              noun: ('store', 'stores'),
              chips: [const BrowseChip(null, 'All'), for (final cat in kStoreCategories) BrowseChip(cat, cat)],
              selectedChip: (f) => f.category,
              onChip: c.setCategory,
              activeFilterCount: (f) => f.activeCount,
              onOpenFilters: (f) async {
                final city = await showModalBottomSheet<_CityChoice>(
                  context: context,
                  showDragHandle: true,
                  builder: (_) => _CitySheet(selected: f.city),
                );
                if (city != null) c.setCity(city.city);
              },
              isFiltered: (f) => !f.isEmpty,
              onClearFilters: () => c.applyFilters(const StoreFilters()),
              emptyIcon: Icons.storefront_outlined,
              emptyTitle: 'No stores match your search',
              emptyMessage: 'Try a different search term, or change the city or category in Filters.',
              header: const _ListYourStore(),
              itemBuilder: (context, s) => _StoreCard(
                store: s,
                onTap: () => context.push(RouteNames.localStorePath(s.slug), extra: s),
              ),
              footer: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Text(
                  'Discounts and promotional codes are provided by store owners. SettledHub is not responsible for '
                  'pricing accuracy, product availability, or the terms and conditions of any offer. Please verify '
                  'directly with the store before making a purchase.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CityChoice {
  const _CityChoice(this.city);
  final String? city;
}

class _CitySheet extends StatelessWidget {
  const _CitySheet({required this.selected});
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('City', style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final city in <String?>[null, ...kStoreCities])
            ListTile(
              title: Text(city ?? 'All Cities'),
              trailing: selected == city ? Icon(Icons.check, color: context.colors.primary) : null,
              selected: selected == city,
              onTap: () => Navigator.pop(context, _CityChoice(city)),
            ),
        ],
      ),
    );
  }
}

class _ListYourStore extends StatelessWidget {
  const _ListYourStore();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Would you like to feature your store on SettledHub?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              'Our local store listings are curated by our admin team. To have your business added, please get in '
              'touch and we will be happy to assist.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => openExternal(context, Uri.parse(AppConfig.contactUrl)),
              icon: const Icon(Icons.mail_outline),
              label: const Text('Contact admin to list your store'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store, required this.onTap});

  final LocalStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: store.coverImage == null
                  ? ColoredBox(
                      color: context.colors.primaryLight,
                      child: Center(child: Icon(Icons.storefront_outlined, size: 40, color: context.colors.primary)),
                    )
                  : ListingImage(url: store.coverImage),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(store.name, style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Pill(store.categoryLabel),
                      if (store.acceptsStudentDiscount) const _Pill('Student Discount', icon: Icons.school_outlined),
                      if (store.promotions.isNotEmpty)
                        _Pill(
                          '${store.promotions.length} ${store.promotions.length == 1 ? 'offer' : 'offers'}',
                          icon: Icons.local_offer_outlined,
                          warm: true,
                        ),
                    ],
                  ),
                  if (store.city != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.place_outlined, size: 14, color: context.colors.textTertiary),
                        const SizedBox(width: 4),
                        Text(store.city!, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.icon, this.warm = false});
  final String text;
  final IconData? icon;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final fg = warm ? context.colors.warning : context.colors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warm ? context.colors.warningLight : context.colors.primaryLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
          Text(
            text,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
