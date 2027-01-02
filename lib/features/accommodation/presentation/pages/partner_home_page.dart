import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/models/partner_home.dart';
import '../../data/repositories/accommodation_repository.dart';
import '../widgets/accommodation_card.dart';
import '../widgets/enquiry_sheet.dart';

/// A partner residence with its room types and enquiry form (website: /accommodation/partner/:id).
class PartnerHomePage extends StatefulWidget {
  const PartnerHomePage({
    super.key,
    required this.id,
    required this.location,
    this.page = 1,
    this.preview,
    this.repository,
  });

  final int id;
  final String location;
  final int page;

  /// The card the user tapped; the browse feed already carries every detail.
  final PartnerHome? preview;
  final AccommodationRepository? repository;

  @override
  State<PartnerHomePage> createState() => _PartnerHomePageState();
}

class _PartnerHomePageState extends State<PartnerHomePage> {
  late final AccommodationRepository _repo = widget.repository ?? AccommodationRepository();
  late PartnerHome? _home = widget.preview;
  String? _error;
  int _photo = 0;

  @override
  void initState() {
    super.initState();
    if (_home == null) _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final home = await _repo.partnerHome(widget.id, location: widget.location, page: widget.page);
      if (mounted) setState(() => _home = home);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _enquire(PartnerHome home, [PartnerRoom? room]) async {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) {
      context.push(RouteNames.signInFrom(RouteNames.partnerHomePath(widget.id, widget.location, widget.page)));
      return;
    }
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => EnquirySheet(
        title: home.name,
        room: room?.name,
        user: auth.user,
        onSend: (request) => _repo.enquirePartner(home, request, room: room),
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enquiry sent. The partner team will contact you soon.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = _home;
    if (home == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _error == null
            ? const Center(child: CircularProgressIndicator())
            : AppErrorView(message: _error!, onRetry: _load),
      );
    }
    final theme = Theme.of(context);
    final signedIn = context.watch<AuthBloc>().state is AuthAuthenticated;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            flexibleSpace: FlexibleSpaceBar(background: _gallery(home)),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList.list(
              children: [
                Text(
                  'Partner residence',
                  style: theme.textTheme.bodySmall?.copyWith(color: context.colors.primary, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(home.name, style: theme.textTheme.headlineSmall),
                if (home.locationName.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(home.locationName, style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 16),
                _priceBox(home, theme),
                const SizedBox(height: 12),
                if (home.bedrooms != null) DetailLine(icon: Icons.bed_outlined, text: 'Bedrooms: ${home.bedrooms}'),
                if (home.bathrooms != null)
                  DetailLine(icon: Icons.bathtub_outlined, text: 'Bathrooms: ${home.bathrooms}'),
                if (home.billsIncluded.isNotEmpty)
                  DetailLine(
                    icon: Icons.bolt_outlined,
                    text: 'Bills included: ${home.billsIncluded.map(Formatters.label).join(', ')}',
                  ),
                if (home.amenities.isNotEmpty) ...[
                  _heading(theme, 'What this place offers'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: home.amenities.take(12).map((a) => Chip(label: Text(Formatters.label(a)))).toList(),
                  ),
                ],
                _heading(theme, 'Rooms'),
                if (home.rooms.isEmpty)
                  Text(
                    'Room details are not available right now. Send an enquiry and the partner team will share them.',
                    style: theme.textTheme.bodyMedium,
                  ),
                for (final room in home.rooms) _room(home, room, theme),
                const SizedBox(height: 16),
                Text(
                  'This residence is listed by a SettledHub partner. SettledHub never takes deposits or payments.',
                  style: theme.textTheme.bodySmall,
                ),
                if (home.partnerLink != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => openExternal(context, Uri.parse(home.partnerLink!)),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('View on partner site'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () => _enquire(home),
            icon: const Icon(Icons.mail_outline),
            label: Text(signedIn ? 'Send enquiry' : 'Sign in to enquire'),
          ),
        ),
      ),
    );
  }

  Widget _gallery(PartnerHome home) {
    if (home.imageUrls.length <= 1) return ListingImage(url: home.coverImage);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: home.imageUrls.length,
          onPageChanged: (i) => setState(() => _photo = i),
          itemBuilder: (_, i) => ListingImage(url: home.imageUrls[i]),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
            child: Text(
              '${_photo + 1} / ${home.imageUrls.length}',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _priceBox(PartnerHome home, ThemeData theme) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: context.colors.primaryLight, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(home.priceLabel, style: theme.textTheme.headlineSmall?.copyWith(color: context.colors.primary)),
        Text('Prices vary by room type and contract length.', style: theme.textTheme.bodySmall),
        if (home.depositLabel != null) Text('Deposit ${home.depositLabel}', style: theme.textTheme.bodyMedium),
      ],
    ),
  );

  Widget _room(PartnerHome home, PartnerRoom room, ThemeData theme) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      title: Text(room.name),
      subtitle: Text(
        [
          room.priceLabel,
          if (!room.available) 'Not available now' else if (room.availableFrom != null) 'From ${room.availableFrom}',
        ].join('\n'),
      ),
      trailing: room.available
          ? TextButton(onPressed: () => _enquire(home, room), child: const Text('Enquire'))
          : null,
    ),
  );

  Widget _heading(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(text, style: theme.textTheme.titleLarge),
  );
}
