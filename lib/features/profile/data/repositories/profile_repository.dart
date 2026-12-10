import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';

/// Editable profile fields (users/dto/update-me.dto.ts).
class ProfileUpdate {
  const ProfileUpdate({this.name, this.phone, this.bio, this.university, this.city});

  final String? name;
  final String? phone;
  final String? bio;
  final String? university;
  final String? city;

  /// Only fields that were given; empty strings clear a field.
  Map<String, dynamic> toJson() => {
        if (name != null) 'name': name!.trim(),
        if (phone != null) 'phone': phone!.trim(),
        if (bio != null) 'bio': bio!.trim(),
        if (university != null) 'university': university!.trim(),
        if (city != null) 'city': city!.trim(),
      };
}

class ProfileRepository {
  ProfileRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<void> update(ProfileUpdate update) => _api.patch(ApiEndpoints.me, data: update.toJson());
}
