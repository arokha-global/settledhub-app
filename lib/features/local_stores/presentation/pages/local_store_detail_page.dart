import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../saved/data/repositories/saved_repository.dart';
import '../../../saved/presentation/widgets/save_button.dart';
import '../../data/models/local_store.dart';
import '../../data/repositories/local_stores_repository.dart';
import '../../../disputes/data/disputes_models.dart';
import '../../../disputes/presentation/report_problem.dart';
import '../../../partner/data/listing_views.dart';

/// Store page (website: /local-stores/:slug): contact, directions and discount codes.
class LocalStoreDetailPage extends StatefulWidget {
  const LocalStoreDetailPage({super.key, required this.slug, this.preview, this.repository});

  final String slug;
  final LocalStore? preview;
  final LocalStoresRepository? repository;

  @override
  State<LocalStoreDetailPage> createState() => _LocalStoreDetailPageState();
}

class _LocalStoreDetailPageState extends State<LocalStoreDetailPage> {
  late final LocalStoresRepository _repo = widget.repository ?? LocalStoresRepository();
  LocalStore? _store;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _store = widget.preview;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final store = await _repo.bySlug(widget.slug);
      ListingViews.record('stores', store.id);
      if (mounted) setState(() => _store = store);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _webUrl => '${AppConfig.websiteUrl}/local-stores/${widget.slug}';

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Copied $code')));
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    if (store == null) {
      return DetailLoadingScaffold(
        loading: _loading,
        error: _error,
        onRetry: _load,
        notFound: 'We couldn’t find a store with this link. It may have been unpublished or removed.',
      );
    }
    final theme = Theme.of(context);
    final directions = store.directionsUri;
    final website = store.websiteUri;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 220,
              actions: [
                IconButton(
                  tooltip: 'Share',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => shareLink(store.name, _webUrl),
                ),
                IconButton(
                  tooltip: 'Open on website',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => openExternal(context, Uri.parse(_webUrl)),
                ),
                if (store.id.isNotEmpty)
                  SaveButton(type: SavedType.store, id: store.id, returnTo: RouteNames.localStorePath(widget.slug)),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: store.coverImage == null
                    ? ColoredBox(
                        color: context.colors.primaryLight,
                        child: Center(child: Icon(Icons.storefront_outlined, size: 72, color: context.colors.primary)),
                      )
                    : Semantics(
                        image: true,
                        label: store.name,
                        child: CachedNetworkImage(imageUrl: store.coverImage!, fit: BoxFit.cover),
                      ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(store.name, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text(store.categoryLabel)),
                        if (store.acceptsStudentDiscount)
                          const Chip(avatar: Icon(Icons.school_outlined, size: 16), label: Text('Student Discount')),
                      ],
                    ),
                    if (_error != null && !_loading)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Could not refresh: $_error', style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    if (store.address.isNotEmpty) DetailLine(icon: Icons.place_outlined, text: store.address),
                    if (store.description != null) ...[
                      const SizedBox(height: 8),
                      SelectableText(store.description!, style: theme.textTheme.bodyLarge),
                    ],
                    const SizedBox(height: 16),
                    if (directions != null)
                      FilledButton.icon(
                        onPressed: () => openExternal(context, directions),
                        icon: const Icon(Icons.directions_outlined),
                        label: const Text('Get directions'),
                      ),
                    if (store.phone != null) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => openExternal(context, telUri(store.phone!)),
                        icon: const Icon(Icons.call_outlined),
                        label: Text('Call ${store.phone}'),
                      ),
                    ],
                    if (store.email != null) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => openExternal(context, Uri(scheme: 'mailto', path: store.email)),
                        icon: const Icon(Icons.mail_outline),
                        label: Text(store.email!, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    if (website != null) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => openExternal(context, website),
                        icon: const Icon(Icons.language),
                        label: Text(store.websiteLabel ?? website.host, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    ReportProblemButton(
                      subject: DisputeSubject(
                        type: DisputeType.listing,
                        subjectId: store.id,
                        subjectModule: 'local_stores',
                        subjectLabel: store.name,
                      ),
                      returnPath: RouteNames.localStorePath(store.slug),
                    ),
                    if (store.promotions.isNotEmpty) ...[
                      const SectionTitle('Active Promotions'),
                      for (final p in store.promotions) _promo(p, theme),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Discounts and promotional codes are provided by store owners. SettledHub is not responsible for '
                      'pricing accuracy, product availability, or the terms and conditions of any offer. Please verify '
                      'directly with the store before making a purchase.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _promo(StorePromotion p, ThemeData theme) {
    final expired = p.isExpired();
    return Card(
      color: context.colors.sand,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(p.title, style: theme.textTheme.titleMedium)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFEA580C), borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    p.discount,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      border: Border.all(color: context.colors.border),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      p.code,
                      style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Copy promo code ${p.code}',
                  onPressed: () => _copy(p.code),
                  icon: const Icon(Icons.copy),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              expired
                  ? 'Expired ${Formatters.date(p.expiry)}'
                  : 'Expires: ${p.expiry == null ? '—' : Formatters.date(p.expiry)}',
              style: theme.textTheme.bodySmall?.copyWith(color: expired ? theme.colorScheme.error : null),
            ),
            if (p.terms != null) Text('Terms: ${p.terms}', style: theme.textTheme.bodySmall),
            if (!expired) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => context.push(RouteNames.storeClaimPath(widget.slug, p.code), extra: (_store, p)),
                icon: const Icon(Icons.qr_code_2),
                label: const Text('Claim Now'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
