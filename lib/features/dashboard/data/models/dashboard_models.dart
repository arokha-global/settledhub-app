import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';
import '../../../accommodation/data/models/accommodation_model.dart';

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

  bool get isLive => status == 'ACTIVE';
  bool get isPending => status == 'PENDING_REVIEW';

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
  List<Object?> get props => [id, status, title, viewCount, saveCount];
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
