import 'package:equatable/equatable.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/network/json.dart';
import '../../../../core/utils/formatters.dart';
import '../repositories/saved_repository.dart';

extension SavedTypeLabels on SavedType {
  /// Website listingTypeLabels, used as group headings.
  String get label => switch (this) {
    SavedType.accommodation => 'Accommodation',
    SavedType.job => 'Job',
    SavedType.marketplace => 'Marketplace',
    SavedType.car => 'Car rental',
    SavedType.event => 'Event',
    SavedType.store => 'Local store',
  };

  String get groupLabel => switch (this) {
    SavedType.accommodation => 'Accommodation',
    SavedType.job => 'Jobs',
    SavedType.marketplace => 'Marketplace',
    SavedType.car => 'Car rentals',
    SavedType.event => 'Events',
    SavedType.store => 'Local stores',
  };

  static SavedType? fromApi(String v) {
    for (final t in SavedType.values) {
      if (t.api == v) return t;
    }
    return null;
  }
}

/// One row of GET /v1/users/me/saved: the saved record plus a short projection of the listing.
class SavedEntry extends Equatable {
  const SavedEntry({
    required this.id,
    required this.type,
    required this.listingId,
    required this.title,
    this.subtitle,
    this.slug,
    this.savedAt,
    this.unavailable = false,
    this.unavailableMessage,
  });

  factory SavedEntry.fromJson(Map<String, dynamic> j) {
    final type = SavedTypeLabels.fromApi(J.str(j['listingType']));
    final l = j['listing'] is Map ? J.map(j['listing']) : null;
    return SavedEntry(
      id: J.id(j['_id']),
      type: type,
      listingId: J.id(j['listingId']),
      title: J.strOrNull(l?['title']) ?? J.strOrNull(l?['name']) ?? 'Saved item',
      subtitle: l == null || type == null ? null : _subtitle(type, l),
      slug: J.strOrNull(l?['slug']),
      savedAt: J.date(j['createdAt']),
      unavailable: l == null || J.boolean(j['listingUnavailable']),
      unavailableMessage: J.strOrNull(j['listingUnavailableMessage']),
    );
  }

  /// Units per the projections in users.service getSaved: rent in pounds, the rest in pence.
  static String? _subtitle(SavedType type, Map<String, dynamic> l) {
    String? join(List<String?> parts) {
      final s = parts.whereType<String>().where((p) => p.trim().isNotEmpty).join(' · ');
      return s.isEmpty ? null : s;
    }

    return switch (type) {
      SavedType.accommodation => join([
        l['rentPerWeek'] == null ? null : Formatters.perWeek(J.dbl(l['rentPerWeek'])),
        J.strOrNull(l['city']),
      ]),
      SavedType.job => J.strOrNull(l['companyName']),
      SavedType.marketplace => l['price'] == null ? null : Formatters.pence(J.dbl(l['price'])),
      SavedType.event =>
        J.boolean(l['isFree']) || J.dbl(l['price']) == 0 ? 'Free' : Formatters.pence2(J.dbl(l['price'])),
      SavedType.car =>
        J.str(l['listingType']) == 'Sell'
            ? (l['buyPrice'] == null ? null : Formatters.pence(J.dbl(l['buyPrice'])))
            : (l['pricePerDay'] == null ? null : '${Formatters.pence(J.dbl(l['pricePerDay']))}/day'),
      SavedType.store => null,
    };
  }

  final String id;

  /// Null for a type this app doesn't know yet.
  final SavedType? type;
  final String listingId;
  final String title;
  final String? subtitle;
  final String? slug;
  final DateTime? savedAt;
  final bool unavailable;
  final String? unavailableMessage;

  String get unavailableText => unavailableMessage ?? 'This listing is unavailable or has been removed.';

  /// In-app route for the listing, or null when it can't be opened.
  String? get path {
    if (unavailable || type == null) return null;
    return switch (type!) {
      SavedType.accommodation => RouteNames.accommodationDetailPath(listingId),
      SavedType.job => RouteNames.jobDetailPath(listingId),
      SavedType.marketplace => RouteNames.marketplaceDetailPath(listingId),
      SavedType.car => RouteNames.carDetailPath(listingId),
      SavedType.event => RouteNames.eventDetailPath(listingId),
      SavedType.store => slug == null ? null : RouteNames.localStorePath(slug!),
    };
  }

  @override
  List<Object?> get props => [id, type, listingId, title, subtitle, unavailable];
}
