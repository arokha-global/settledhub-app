import 'package:flutter/material.dart';
import '../../../../shared/widgets/detail_widgets.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../accommodation/presentation/widgets/accommodation_card.dart';
import '../../../saved/data/repositories/saved_repository.dart';
import '../../../saved/presentation/widgets/save_button.dart';
import '../../data/models/marketplace_item.dart';
import '../../data/repositories/marketplace_repository.dart';
import '../../../messages/data/messages_models.dart';
import '../../../messages/presentation/widgets/message_parts.dart';
import '../../../disputes/data/disputes_models.dart';
import '../../../disputes/presentation/report_problem.dart';
import '../../../partner/data/listing_views.dart';

/// Marketplace item (website: /marketplace/:id). Contact goes straight to the
/// seller by phone, WhatsApp or their link, as on the website.
class MarketplaceDetailPage extends StatefulWidget {
  const MarketplaceDetailPage({super.key, required this.id, this.preview, this.repository});

  final String id;
  final MarketplaceItem? preview;
  final MarketplaceRepository? repository;

  @override
  State<MarketplaceDetailPage> createState() => _MarketplaceDetailPageState();
}

class _MarketplaceDetailPageState extends State<MarketplaceDetailPage> {
  late final MarketplaceRepository _repo = widget.repository ?? MarketplaceRepository();
  MarketplaceItem? _item;
  bool _loading = true;
  String? _error;
  int _photo = 0;

  @override
  void initState() {
    super.initState();
    _item = widget.preview;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final item = await _repo.byId(widget.id);
      ListingViews.record('marketplace', item.id);
      if (mounted) setState(() => _item = item);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Uri uri) async {
    final ok = await launchExternal(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open that on this phone')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : AppErrorView(message: _error ?? 'Item not found', onRetry: _load),
      );
    }
    final theme = Theme.of(context);
    // The list payload has no contact fields; wait for the full item before offering them.
    final contactReady = !_loading || item.hasContact;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 320,
              actions: [
                IconButton(
                  tooltip: 'Open on website',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => _open(Uri.parse('${AppConfig.websiteUrl}/marketplace/${item.id}')),
                ),
                SaveButton(
                  type: SavedType.marketplace,
                  id: item.id,
                  returnTo: RouteNames.marketplaceDetailPath(item.id),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(background: _gallery(item)),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.priceLabel,
                      style: theme.textTheme.headlineMedium?.copyWith(color: context.colors.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(item.title, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (item.conditionLabel != null) Chip(label: Text(item.conditionLabel!)),
                        if (item.category != null) Chip(label: Text(item.categoryLabel)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (item.locationLabel.isNotEmpty) _line(Icons.place_outlined, item.locationLabel),
                    if (item.createdAt != null) _line(Icons.schedule, 'Listed ${Formatters.relative(item.createdAt)}'),
                    if (_error != null && !_loading)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Could not refresh: $_error', style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    if (item.description != null) ...[
                      const SizedBox(height: 20),
                      Text('Description', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 8),
                      SelectableText(item.description!, style: theme.textTheme.bodyLarge),
                    ],
                    const SizedBox(height: 24),
                    Text('Seller', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (!contactReady)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      _sellerCard(item, theme),
                    const SizedBox(height: 16),
                    Text(
                      'Meet in a public place and check the item before paying. SettledHub does not handle payments.',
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

  Widget _sellerCard(MarketplaceItem item, ThemeData theme) {
    final whatsApp = item.whatsAppUri;
    final link = item.linkUri;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: context.colors.primaryLight,
                  child: Text(
                    Formatters.initials(item.posterName ?? 'Seller'),
                    style: TextStyle(color: context.colors.primary, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(item.posterName ?? 'Seller', style: theme.textTheme.titleMedium)),
              ],
            ),
            if (!item.hasContact)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('The seller has not added contact details yet.', style: theme.textTheme.bodyMedium),
              ),
            if (item.contactPhone != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _open(Uri(scheme: 'tel', path: item.contactPhone!.replaceAll(' ', ''))),
                icon: const Icon(Icons.call_outlined),
                label: Text('Call ${item.contactPhone}'),
              ),
            ],
            if (whatsApp != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _open(whatsApp),
                icon: const Icon(Icons.chat_outlined),
                label: const Text('Message on WhatsApp'),
              ),
            ],
            if (link != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _open(link),
                icon: const Icon(Icons.link),
                label: Text(item.linkDisplayName ?? link.host, overflow: TextOverflow.ellipsis),
              ),
            ],
            const SizedBox(height: 10),
            MessageOwnerButton(
              module: MessageModule.marketplace,
              listingId: item.id,
              ownerId: item.ownerId,
              listingTitle: item.title,
              returnPath: RouteNames.marketplaceDetailPath(item.id),
              label: 'Message the seller',
            ),
            ReportProblemButton(
              subject: DisputeSubject(
                type: DisputeType.listing,
                subjectId: item.id,
                subjectModule: 'marketplace',
                subjectLabel: item.title,
              ),
              returnPath: RouteNames.marketplaceDetailPath(item.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gallery(MarketplaceItem item) {
    if (item.photos.length <= 1) return ListingImage(url: item.coverPhoto);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: item.photos.length,
          onPageChanged: (i) => setState(() => _photo = i),
          itemBuilder: (_, i) => ListingImage(url: item.photos[i]),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
            child: Text(
              '${_photo + 1} / ${item.photos.length}',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _line(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 16, color: context.colors.textTertiary),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    ),
  );
}
