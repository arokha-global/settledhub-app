import '../../../../core/network/json.dart';
import '../../domain/entities/user_entity.dart';

/// Parses the user document from /v1/users/me or /auth/session.
/// Roles arrive as `[{ role, status }]` (users/me) or `['USER']` (session);
/// only APPROVED roles count, as in the website's normalizeUser().
class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.email,
    required super.name,
    super.avatar,
    super.phone,
    super.bio,
    super.university,
    super.city,
    super.roles,
    super.emailVerified,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final profile = J.map(json['profile']);
    final fallbackName = [J.strOrNull(profile['firstName']), J.strOrNull(profile['lastName'])]
        .whereType<String>()
        .join(' ');
    return UserModel(
      id: J.id(json['_id'] ?? json['id']),
      email: J.str(json['email']),
      name: J.strOrNull(json['name']) ?? (fallbackName.isEmpty ? '' : fallbackName),
      avatar: J.strOrNull(json['avatar']),
      phone: J.strOrNull(json['phone']),
      bio: J.strOrNull(json['bio']),
      university: J.strOrNull(json['university']),
      city: J.strOrNull(json['city']),
      roles: normalizeRoles(json['roles']),
      emailVerified: J.boolean(json['emailVerified']),
    );
  }

  static List<String> normalizeRoles(dynamic raw) {
    final out = <String>[];
    for (final r in J.list(raw)) {
      if (r is String && r.isNotEmpty) {
        out.add(r);
      } else if (r is Map) {
        final role = J.strOrNull(r['role']);
        final status = J.strOrNull(r['status']);
        if (role != null && (status == null || status == 'APPROVED')) out.add(role);
      }
    }
    return out.isEmpty ? const ['USER'] : out;
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'email': email,
        'name': name,
        'avatar': avatar,
        'phone': phone,
        'bio': bio,
        'university': university,
        'city': city,
        'roles': roles,
        'emailVerified': emailVerified,
      };
}
