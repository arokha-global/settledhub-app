import 'package:equatable/equatable.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/json.dart';
import '../../../accommodation/data/models/accommodation_model.dart';

/// GET /v1/users/me/listings `listingType` values, with the website's tab labels.
enum ListingModule {
  accommodation('accommodation', 'Accommodation'),
  jobs('jobs', 'Jobs'),
  marketplace('marketplace', 'Marketplace'),
  events('events', 'Events'),
  advisers('advisers', 'Advisers'),
  cars('cars', 'Car Rentals');

  const ListingModule(this.api, this.label);
  final String api;
  final String label;

  static ListingModule? fromApi(String v) {
    final low = v.toLowerCase();
    for (final m in values) {
      if (m.api == low) return m;
    }
    return null;
  }
}

/// Website status filters. Pending covers both PENDING (events) and PENDING_REVIEW (the rest).
enum ListingStatusGroup {
  active('Active', {'ACTIVE', 'APPROVED', 'VERIFIED'}),
  pending('Pending', {'PENDING', 'PENDING_REVIEW'}),
  draft('Draft', {'DRAFT'}),
  rejected('Rejected', {'REJECTED'}),
  archived('Archived', {'ARCHIVED', 'EXPIRED'}),
  sold('Sold', {'SOLD'});

  const ListingStatusGroup(this.label, this.statuses);
  final String label;
  final Set<String> statuses;

  static ListingStatusGroup? of(String status) {
    final up = status.toUpperCase();
    for (final g in values) {
      if (g.statuses.contains(up)) return g;
    }
    return null;
  }
}

/// One of the user's own listings, any module (users.service.ts UnifiedListing).
class MyListing extends Equatable {
  const MyListing({
    required this.id,
    required this.listingType,
    required this.title,
    required this.status,
    this.priceDisplay,
    this.viewCount = 0,
    this.saveCount = 0,
    this.thumbnail,
    this.createdAt,
    this.rejectionReason,
    this.canResubmit = false,
  });

  final String id;
  final String listingType;
  final String title;
  final String status;
  final String? priceDisplay;
  final int viewCount;
  final int saveCount;
  final String? thumbnail;
  final DateTime? createdAt;

  /// From /v1/dashboard/listings: the moderator's note on a rejected listing.
  final String? rejectionReason;

  /// Draft, rejected and expired listings can be sent back for review.
  final bool canResubmit;

  ListingModule? get module => ListingModule.fromApi(listingType);

  /// The website's button label for resubmitting.
  String get resubmitLabel => switch (status.toUpperCase()) {
    'DRAFT' => 'Send for review',
    'EXPIRED' => 'Renew',
    _ => 'Resubmit',
  };

  MyListing copyWith({String? status, String? rejectionReason, bool clearReason = false, bool? canResubmit}) =>
      MyListing(
        id: id,
        listingType: listingType,
        title: title,
        status: status ?? this.status,
        priceDisplay: priceDisplay,
        viewCount: viewCount,
        saveCount: saveCount,
        thumbnail: thumbnail,
        createdAt: createdAt,
        rejectionReason: clearReason ? null : (rejectionReason ?? this.rejectionReason),
        canResubmit: canResubmit ?? this.canResubmit,
      );
  ListingStatusGroup? get statusGroup => ListingStatusGroup.of(status);

  bool get isLive => statusGroup == ListingStatusGroup.active;
  bool get isPending => statusGroup == ListingStatusGroup.pending;

  /// Public in-app page; only live listings are shown to others.
  String? get publicPath {
    if (!isLive) return null;
    return switch (module) {
      ListingModule.accommodation => RouteNames.accommodationDetailPath(id),
      ListingModule.jobs => RouteNames.jobDetailPath(id),
      ListingModule.marketplace => RouteNames.marketplaceDetailPath(id),
      ListingModule.events => RouteNames.eventDetailPath(id),
      ListingModule.cars => RouteNames.carDetailPath(id),
      ListingModule.advisers => RouteNames.adviserDetailPath(id),
      null => null,
    };
  }

  /// Website owner view (dashboard), used for listings that are not live yet.
  Uri? get websiteViewUri => switch (module) {
    ListingModule.accommodation => Uri.parse('${AppConfig.websiteUrl}/dashboard/listings/$id'),
    ListingModule.events => Uri.parse('${AppConfig.websiteUrl}/dashboard/listings/$id?type=events'),
    ListingModule.marketplace => Uri.parse('${AppConfig.websiteUrl}/dashboard/listings/$id?type=marketplace'),
    ListingModule.cars => Uri.parse('${AppConfig.websiteUrl}/car-rentals/$id'),
    ListingModule.advisers => Uri.parse('${AppConfig.websiteUrl}/dashboard/advisory/preview'),
    _ => null,
  };

  /// Website edit pages. Jobs can only be edited by admins.
  Uri? get websiteEditUri => switch (module) {
    ListingModule.accommodation => Uri.parse('${AppConfig.websiteUrl}/dashboard/listings/$id/edit'),
    ListingModule.events => Uri.parse('${AppConfig.websiteUrl}/dashboard/listings/$id/edit?type=events'),
    ListingModule.marketplace => Uri.parse('${AppConfig.websiteUrl}/dashboard/listings/$id/edit?type=marketplace'),
    ListingModule.cars => Uri.parse('${AppConfig.websiteUrl}/dashboard/cars/$id/edit'),
    ListingModule.advisers => Uri.parse('${AppConfig.websiteUrl}/dashboard/advisory/edit'),
    _ => null,
  };

  /// Owner actions the API supports (and the website offers).
  bool get canMarkSold => module == ListingModule.accommodation && statusGroup != ListingStatusGroup.sold;
  bool get canDeactivate => module == ListingModule.accommodation && status.toUpperCase() != 'ARCHIVED';

  /// Only accommodation and events have an owner DELETE endpoint.
  bool get canDelete => module == ListingModule.accommodation || module == ListingModule.events;

  factory MyListing.fromJson(Map<String, dynamic> json) {
    final thumb = J.strOrNull(json['thumbnail']);
    return MyListing(
      id: J.id(json['id'] ?? json['_id']),
      listingType: J.str(json['listingType'], 'LISTING'),
      title: J.str(json['title'], 'Untitled'),
      status: J.str(json['status'], 'DRAFT'),
      priceDisplay: J.strOrNull(json['priceDisplay']),
      viewCount: J.integer(json['viewCount']),
      saveCount: J.integer(json['saveCount']),
      thumbnail: thumb == null ? null : Accommodation.resolveUrl(thumb),
      createdAt: J.date(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [id, status, title, viewCount, saveCount, rejectionReason, canResubmit];
}

/// In-app notification (schemas/notification.schema.ts).
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.link,
    this.isRead = false,
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String message;

  /// Website path, e.g. /dashboard/listings or /accommodation/abc.
  final String? link;
  final bool isRead;
  final DateTime? createdAt;

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        type: type,
        title: title,
        message: message,
        link: link,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: J.id(json['_id'] ?? json['id']),
        type: J.str(json['type'], 'general'),
        title: J.str(json['title']),
        message: J.str(json['message']),
        link: J.strOrNull(json['link']),
        isRead: J.boolean(json['isRead']),
        createdAt: J.date(json['createdAt']),
      );

  @override
  List<Object?> get props => [id, isRead, title];
}
