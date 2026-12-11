import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../saved/data/repositories/saved_repository.dart';
import '../../../saved/presentation/widgets/save_button.dart';
import '../../data/models/event_model.dart';
import '../../data/repositories/events_repository.dart';
import '../../../messages/data/messages_models.dart';
import '../../../messages/presentation/widgets/message_parts.dart';
import '../../../disputes/data/disputes_models.dart';
import '../../../disputes/presentation/report_problem.dart';

/// Event (website: /events/:id). Like the website there is no RSVP or checkout:
/// "For Passes and more Info" lists the organiser's phone, WhatsApp and links.
class EventDetailPage extends StatefulWidget {
  const EventDetailPage({super.key, required this.id, this.preview, this.repository});

  final String id;
  final EventItem? preview;
  final EventsRepository? repository;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late final EventsRepository _repo = widget.repository ?? EventsRepository();
  EventItem? _event;
  List<EventItem> _related = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _event = widget.preview;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final event = await _repo.byId(widget.id);
      if (!mounted) return;
      setState(() => _event = event);
      final related = await _repo.related(event).catchError((_) => <EventItem>[]);
      if (mounted) setState(() => _related = related);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _webUrl => '${AppConfig.websiteUrl}/events/${widget.id}';

  @override
  Widget build(BuildContext context) {
    final event = _event;
    if (event == null) {
      return DetailLoadingScaffold(
        loading: _loading,
        error: _error,
        onRetry: _load,
        notFound: 'This event may have been removed or the link is incorrect.',
      );
    }
    final theme = Theme.of(context);
    // The list payload has no contact fields; wait for the full event before showing them.
    final full = !_loading || event.hasPassesInfo;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 240,
              actions: [
                IconButton(
                  tooltip: 'Share',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => shareLink(event.title, _webUrl),
                ),
                IconButton(
                  tooltip: 'Open on website',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => openExternal(context, Uri.parse(_webUrl)),
                ),
                SaveButton(type: SavedType.event, id: event.id, returnTo: RouteNames.eventDetailPath(event.id)),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: event.bannerImage == null
                    ? ColoredBox(
                        color: context.colors.primaryLight,
                        child: Center(child: Icon(Icons.event_outlined, size: 72, color: context.colors.primary)),
                      )
                    : Semantics(
                        image: true,
                        label: event.title,
                        child: CachedNetworkImage(imageUrl: event.bannerImage!, fit: BoxFit.cover),
                      ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (event.category != null) Chip(label: Text(event.categoryLabel)),
                        if (event.isFree)
                          const Chip(label: Text('Free'))
                        else if (event.pricePence != null)
                          Chip(label: Text(event.priceLabel)),
                        if (event.isOnline) const Chip(avatar: Icon(Icons.public, size: 16), label: Text('Online')),
                        if (event.alcoholServed) const Chip(label: Text('Alcohol served')),
                      ],
                    ),
                    if (_error != null && !_loading)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Could not refresh: $_error', style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        child: Column(
                          children: [
                            if (event.date != null)
                              DetailLine(icon: Icons.calendar_month_outlined, text: Formatters.date(event.date)),
                            if (event.time != null) DetailLine(icon: Icons.schedule, text: event.time!),
                            DetailLine(
                              icon: event.isOnline ? Icons.public : Icons.place_outlined,
                              text: event.isOnline ? 'Online Event' : (event.venue ?? event.city ?? 'TBA'),
                            ),
                            if (!event.isOnline && event.venue != null && event.city != null)
                              DetailLine(icon: Icons.location_city_outlined, text: event.city!),
                            if (event.duration != null) DetailLine(icon: Icons.hourglass_bottom, text: event.duration!),
                            if (event.ageLimit != null)
                              DetailLine(icon: Icons.group_outlined, text: 'Age limit – ${event.ageLimit}yrs+'),
                            DetailLine(icon: Icons.currency_pound, text: event.priceLabel, bold: !event.isFree),
                            if (event.capacity != null)
                              DetailLine(icon: Icons.groups_outlined, text: '${event.capacity} max attendees'),
                          ],
                        ),
                      ),
                    ),
                    if (event.description != null) ...[
                      const SectionTitle('About this Event'),
                      SelectableText(event.description!, style: theme.textTheme.bodyLarge),
                    ],
                    if (!full)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (event.hasPassesInfo) ...[
                      const SectionTitle('For Passes and more Info'),
                      _passes(event),
                    ],
                    const SectionTitle('Organiser'),
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: context.colors.primaryLight,
                          foregroundImage: event.hostAvatar == null
                              ? null
                              : CachedNetworkImageProvider(event.hostAvatar!),
                          child: Text(
                            Formatters.initials(event.organiserLabel),
                            style: TextStyle(color: context.colors.primary, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(event.organiserLabel, style: theme.textTheme.titleMedium)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const InfoNotice(
                      points: [
                        'Refunds (if any) are determined by the event organiser or ticket provider. '
                            'Please check their terms before making any purchase.',
                      ],
                    ),
                    if (_related.isNotEmpty) ...[
                      const SectionTitle('Related Events'),
                      for (final r in _related)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: context.colors.primaryLight,
                            child: Icon(Icons.event_outlined, color: context.colors.primary),
                          ),
                          title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text([Formatters.date(r.date), ?r.city].join(' · ')),
                          onTap: () => context.push(RouteNames.eventDetailPath(r.id), extra: r),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passes(EventItem event) {
    final whatsApp = event.whatsAppUri;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (event.contactPhone != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FilledButton.icon(
              onPressed: () => openExternal(context, telUri(event.contactPhone!)),
              icon: const Icon(Icons.call_outlined),
              label: Text('Call ${event.contactPhone}'),
            ),
          ),
        if (whatsApp != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
              onPressed: () => openExternal(context, whatsApp),
              icon: const Icon(Icons.chat_outlined),
              label: Text('WhatsApp ${event.whatsAppNumber}'),
            ),
          ),
        for (final link in event.links)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
              onPressed: () => openExternal(context, link.url),
              icon: const Icon(Icons.link),
              label: Text(link.label, overflow: TextOverflow.ellipsis),
            ),
          ),
        MessageOwnerButton(
          module: MessageModule.events,
          listingId: event.id,
          ownerId: event.ownerId,
          listingTitle: event.title,
          returnPath: RouteNames.eventDetailPath(event.id),
          label: 'Message the organiser',
        ),
        ReportProblemButton(
          subject: DisputeSubject(
            type: DisputeType.listing,
            subjectId: event.id,
            subjectModule: 'events',
            subjectLabel: event.title,
          ),
          returnPath: RouteNames.eventDetailPath(event.id),
        ),
      ],
    );
  }
}
