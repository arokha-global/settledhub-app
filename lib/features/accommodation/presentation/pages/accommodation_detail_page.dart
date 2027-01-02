import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/detail_widgets.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/models/accommodation_model.dart';
import '../../data/repositories/accommodation_repository.dart';
import '../widgets/accommodation_card.dart';
import '../widgets/enquiry_sheet.dart';
import '../../../messages/data/messages_models.dart';
import '../../../messages/presentation/widgets/message_parts.dart';
import '../../../disputes/data/disputes_models.dart';
import '../../../disputes/presentation/report_problem.dart';
import '../../../partner/data/listing_views.dart';

/// Listing detail + enquiry (website: /accommodation/:id).
class AccommodationDetailPage extends StatefulWidget {
  const AccommodationDetailPage({super.key, required this.id, this.preview, this.repository});

  final String id;

  /// The card the user tapped, shown while the full listing loads.
  final Accommodation? preview;
  final AccommodationRepository? repository;

  @override
  State<AccommodationDetailPage> createState() => _AccommodationDetailPageState();
}

class _AccommodationDetailPageState extends State<AccommodationDetailPage> {
  late final AccommodationRepository _repo = widget.repository ?? AccommodationRepository();
  Accommodation? _item;
  String? _error;
  bool _loading = true;
  bool _saved = false;
  bool _saving = false;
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
      ListingViews.record('accommodation', item.id);
      if (!mounted) return;
      setState(() => _item = item);
      if (context.read<AuthBloc>().state is AuthAuthenticated) {
        final ids = await _repo.savedIds();
        if (mounted) setState(() => _saved = ids.contains(widget.id));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _signedIn => context.read<AuthBloc>().state is AuthAuthenticated;

  void _requireSignIn() => context.push(RouteNames.signInFrom(RouteNames.accommodationDetailPath(widget.id)));

  Future<void> _toggleSave() async {
    if (!_signedIn) return _requireSignIn();
    setState(() {
      _saving = true;
      _saved = !_saved;
    });
    try {
      await _repo.toggleSaved(widget.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saved = !_saved);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _enquire(Accommodation item) async {
    if (!_signedIn) return _requireSignIn();
    final user = (context.read<AuthBloc>().state as AuthAuthenticated).user;
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => EnquirySheet(
        title: item.title,
        availableFrom: item.availableFrom,
        user: user,
        onSend: (request) => _repo.enquire(item.id, request),
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enquiry sent. The host will contact you soon.')));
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
            : AppErrorView(message: _error ?? 'Listing not found', onRetry: _load),
      );
    }
    final theme = Theme.of(context);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 280,
              actions: [
                IconButton(
                  tooltip: 'Open on website',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => openExternal(context, Uri.parse(AppConfig.accommodationUrl(item.id))),
                ),
                IconButton(
                  tooltip: _saved ? 'Remove from saved' : 'Save',
                  onPressed: _saving ? null : _toggleSave,
                  icon: Icon(
                    _saved ? Icons.favorite : Icons.favorite_border,
                    color: _saved ? context.colors.error : null,
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(background: _gallery(item)),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_error != null && !_loading)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text('Could not refresh: $_error', style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    Text(item.title, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    if (item.locationLabel.isNotEmpty)
                      Text(
                        [item.street, item.locationLabel].whereType<String>().join(', '),
                        style: theme.textTheme.bodyMedium,
                      ),
                    if (item.nearestUni != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.school_outlined, size: 16, color: context.colors.textTertiary),
                          const SizedBox(width: 4),
                          Expanded(child: Text('Near ${item.nearestUni}', style: theme.textTheme.bodySmall)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    _priceBox(item, theme),
                    const SizedBox(height: 20),
                    _facts(item),
                    if (item.description != null) ...[
                      _heading(theme, 'About this place'),
                      Text(item.description!, style: theme.textTheme.bodyLarge),
                    ],
                    if (item.amenities.isNotEmpty) ...[
                      _heading(theme, 'Amenities'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: item.amenities.map((a) => Chip(label: Text(Formatters.label(a)))).toList(),
                      ),
                    ],
                    if (item.hasBillsIncluded || item.billsDetail != null) ...[
                      _heading(theme, 'Bills'),
                      if (item.hasBillsIncluded)
                        Text(
                          'Included: ${item.billsIncluded.map(Formatters.label).join(', ')}',
                          style: theme.textTheme.bodyLarge,
                        ),
                      if (item.billsDetail != null) Text(item.billsDetail!, style: theme.textTheme.bodyMedium),
                    ],
                    if (item.hostName != null && item.hostName!.isNotEmpty) ...[
                      _heading(theme, 'Listed by'),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: context.colors.primaryLight,
                          child: Text(
                            Formatters.initials(item.hostName),
                            style: TextStyle(color: context.colors.primary, fontWeight: FontWeight.w700),
                          ),
                        ),
                        title: Text(item.hostName!),
                        subtitle: item.posterType == null ? null : Text(Formatters.label(item.posterType)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () => _enquire(item),
                icon: const Icon(Icons.mail_outline),
                label: Text(_signedIn ? 'Send enquiry' : 'Sign in to enquire'),
              ),
              const SizedBox(height: 8),
              MessageOwnerButton(
                module: MessageModule.accommodation,
                listingId: item.id,
                ownerId: item.ownerId,
                listingTitle: item.title,
                returnPath: RouteNames.accommodationDetailPath(item.id),
              ),
              ReportProblemButton(
                subject: DisputeSubject(
                  type: DisputeType.listing,
                  subjectId: item.id,
                  subjectModule: 'accommodation',
                  subjectLabel: item.title,
                ),
                returnPath: RouteNames.accommodationDetailPath(item.id),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gallery(Accommodation item) {
    if (item.imageUrls.length <= 1) return ListingImage(url: item.coverImage);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: item.imageUrls.length,
          onPageChanged: (i) => setState(() => _photo = i),
          itemBuilder: (_, i) => ListingImage(url: item.imageUrls[i]),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
            child: Text(
              '${_photo + 1} / ${item.imageUrls.length}',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _priceBox(Accommodation item, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.colors.primaryLight, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Formatters.perWeek(item.rentPerWeek),
                  style: theme.textTheme.headlineSmall?.copyWith(color: context.colors.primary),
                ),
                if (item.rentPerMonth != null)
                  Text('about ${Formatters.gbp(item.rentPerMonth)} per month', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (item.deposit != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Deposit', style: theme.textTheme.bodySmall),
                Text(Formatters.gbp(item.deposit), style: theme.textTheme.titleMedium),
              ],
            ),
        ],
      ),
    );
  }

  Widget _facts(Accommodation item) {
    final facts = <(IconData, String, String)>[
      if (item.propertyType != null) (Icons.home_outlined, 'Type', Formatters.label(item.propertyType)),
      if (item.bedrooms != null) (Icons.bed_outlined, 'Bedrooms', '${item.bedrooms}'),
      if (item.bathrooms != null) (Icons.bathtub_outlined, 'Bathrooms', '${item.bathrooms}'),
      if (item.availableFrom != null)
        (Icons.event_available_outlined, 'Available', Formatters.date(item.availableFrom)),
      if (item.minLease != null) (Icons.timelapse_outlined, 'Min. lease', Formatters.label(item.minLease)),
      if (item.furnished != null) (Icons.chair_outlined, 'Furnished', Formatters.label(item.furnished)),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final (icon, label, value) in facts)
          SizedBox(
            width: 150,
            child: Row(
              children: [
                Icon(icon, size: 22, color: context.colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: Theme.of(context).textTheme.bodySmall),
                      Text(
                        value,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _heading(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(text, style: theme.textTheme.titleLarge),
  );
}
