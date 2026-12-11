import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../accommodation/presentation/widgets/accommodation_card.dart';
import '../../../saved/data/repositories/saved_repository.dart';
import '../../../saved/presentation/widgets/save_button.dart';
import '../../data/models/car_listing.dart';
import '../../data/repositories/car_rentals_repository.dart';
import 'car_rentals_page.dart';
import '../../../messages/data/messages_models.dart';
import '../../../messages/presentation/widgets/message_parts.dart';
import '../../../disputes/data/disputes_models.dart';
import '../../../disputes/presentation/report_problem.dart';

/// Car listing (website: /car-rentals/:id). Contact goes straight to the seller
/// by email or phone, as on the website.
class CarDetailPage extends StatefulWidget {
  const CarDetailPage({super.key, required this.id, this.preview, this.repository});

  final String id;
  final CarListing? preview;
  final CarRentalsRepository? repository;

  @override
  State<CarDetailPage> createState() => _CarDetailPageState();
}

class _CarDetailPageState extends State<CarDetailPage> {
  late final CarRentalsRepository _repo = widget.repository ?? CarRentalsRepository();
  CarListing? _car;
  bool _loading = true;
  String? _error;
  int _photo = 0;

  @override
  void initState() {
    super.initState();
    _car = widget.preview;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final car = await _repo.byId(widget.id);
      if (mounted) setState(() => _car = car);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _webUrl => '${AppConfig.websiteUrl}/car-rentals/${widget.id}';

  /// Website "Additional Vehicle Information" rows, in the same order.
  List<(String, String)> _details(CarListing car) => [
    if (car.fuelLabel != null) ('Fuel Type', car.fuelLabel!),
    if (car.transmissionLabel != null) ('Transmission', car.transmissionLabel!),
    if (car.seats != null) ('Seats', '${car.seats}'),
    if (car.mileageLabel != null) ('Mileage', car.mileageLabel!),
    if (car.year != null) ('Make Year', '${car.year}'),
    if (car.colour != null) ('Colour', car.colour!),
    if (car.motExpiry != null) ('MOT Expiry', Formatters.date(car.motExpiry)),
    if (car.registrationNumber != null) ('Registration', car.registrationNumber!),
    if (car.partnerVerified) ('Vehicle Certified', 'Yes'),
    if (!car.isRent) ('Negotiable', car.isNegotiable ? 'Yes' : 'No'),
    if (car.isRent && car.depositLabel != null) ('Deposit', car.depositLabel!),
    ('Availability', car.isAvailable ? 'Available' : 'Unavailable'),
    if (car.region != null) ('Region', car.region!),
    if (car.postcode != null) ('Postcode', car.postcode!.toUpperCase()),
  ];

  @override
  Widget build(BuildContext context) {
    final car = _car;
    if (car == null) {
      return DetailLoadingScaffold(
        loading: _loading,
        error: _error,
        onRetry: _load,
        notFound: 'This listing may have been removed or the link is incorrect.',
      );
    }
    final theme = Theme.of(context);
    // The list payload has only the first photo and no contact fields.
    final full = !_loading;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 260,
              actions: [
                IconButton(
                  tooltip: 'Share',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => shareLink(car.detailTitle, _webUrl),
                ),
                IconButton(
                  tooltip: 'Open on website',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => openExternal(context, Uri.parse(_webUrl)),
                ),
                SaveButton(type: SavedType.car, id: car.id, returnTo: RouteNames.carDetailPath(car.id)),
              ],
              flexibleSpace: FlexibleSpaceBar(background: _gallery(car)),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(car.priceLabel, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                    if (!car.isRent && car.isNegotiable) const Chip(label: Text('Negotiable')),
                    if (car.isRent && (car.depositPence ?? 0) > 0)
                      Text('Deposit ${car.depositLabel}', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Text(car.detailTitle, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      [?car.fuelLabel, if (car.mileage != null) car.mileageLabel!, ?car.transmissionLabel].join(' · '),
                      style: theme.textTheme.bodyMedium,
                    ),
                    DetailLine(
                      icon: Icons.place_outlined,
                      text: car.locationLabel == '—' ? (car.city ?? '—') : car.locationLabel,
                    ),
                    if (car.createdAt != null)
                      DetailLine(icon: Icons.schedule, text: 'Posted ${Formatters.relative(car.createdAt)}'),
                    if (_error != null && !_loading)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Could not refresh: $_error', style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    if (car.description != null) ...[
                      const SectionTitle('Description'),
                      SelectableText(car.description!, style: theme.textTheme.bodyLarge),
                    ],
                    const SectionTitle('Additional Vehicle Information'),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        child: Column(
                          children: [
                            for (final (label, value) in _details(car))
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
                                    Flexible(
                                      child: Text(
                                        value,
                                        textAlign: TextAlign.end,
                                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SectionTitle('Contact Information'),
                    if (!full)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      _contact(car, theme),
                    const SizedBox(height: 20),
                    const InfoNotice(
                      title: 'Safety tips',
                      points: [
                        'Inspect the vehicle in person before paying.',
                        'Verify the V5C / registration documents.',
                        'Use traceable payment methods only.',
                      ],
                    ),
                    const SizedBox(height: 16),
                    const LicenceNotice(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contact(CarListing car, ThemeData theme) {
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
                  foregroundImage: car.sellerAvatar == null ? null : CachedNetworkImageProvider(car.sellerAvatar!),
                  child: Text(
                    Formatters.initials(car.sellerLabel),
                    style: TextStyle(color: context.colors.primary, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(car.sellerLabel, style: theme.textTheme.titleMedium),
                      if (car.sellerCity != null) Text(car.sellerCity!, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (car.contactPhone != null)
              FilledButton.icon(
                onPressed: () => openExternal(context, telUri(car.contactPhone!)),
                icon: const Icon(Icons.call_outlined),
                label: Text('Call ${car.contactPhone}'),
              )
            else
              const DetailLine(icon: Icons.phone_disabled_outlined, text: 'Phone not provided'),
            const SizedBox(height: 10),
            if (car.contactEmail != null)
              OutlinedButton.icon(
                onPressed: () => openExternal(
                  context,
                  Uri(scheme: 'mailto', path: car.contactEmail, queryParameters: {'subject': car.detailTitle}),
                ),
                icon: const Icon(Icons.mail_outline),
                label: Text('Email ${car.contactEmail}', overflow: TextOverflow.ellipsis),
              )
            else
              const DetailLine(icon: Icons.mail_outline, text: 'Email not provided'),
            const SizedBox(height: 10),
            MessageOwnerButton(
              module: MessageModule.carRentals,
              listingId: car.id,
              ownerId: car.ownerId,
              listingTitle: car.detailTitle,
              returnPath: RouteNames.carDetailPath(car.id),
              label: 'Message the seller',
            ),
            ReportProblemButton(
              subject: DisputeSubject(
                type: DisputeType.listing,
                subjectId: car.id,
                subjectModule: 'car_rentals',
                subjectLabel: car.detailTitle,
              ),
              returnPath: RouteNames.carDetailPath(car.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gallery(CarListing car) {
    if (car.photos.length <= 1) {
      return car.coverPhoto == null
          ? ColoredBox(
              color: context.colors.surfaceMuted,
              child: Center(child: Icon(Icons.directions_car_outlined, size: 72, color: context.colors.textTertiary)),
            )
          : ListingImage(url: car.coverPhoto);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: car.photos.length,
          onPageChanged: (i) => setState(() => _photo = i),
          itemBuilder: (_, i) => Semantics(
            image: true,
            label: '${car.title} photo ${i + 1} of ${car.photos.length}',
            child: ListingImage(url: car.photos[i]),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
            child: Text(
              '${_photo + 1} / ${car.photos.length}',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}
