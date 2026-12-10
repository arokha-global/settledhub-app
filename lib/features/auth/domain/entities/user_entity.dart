import 'package:equatable/equatable.dart';

/// The signed-in SettledHub account (GET /v1/users/me).
class UserEntity extends Equatable {
  const UserEntity({
    required this.id,
    required this.email,
    required this.name,
    this.avatar,
    this.phone,
    this.bio,
    this.university,
    this.city,
    this.roles = const ['USER'],
    this.emailVerified = false,
  });

  final String id;
  final String email;
  final String name;
  final String? avatar;
  final String? phone;
  final String? bio;
  final String? university;
  final String? city;

  /// Approved roles only, e.g. USER, EMPLOYER, ADMIN.
  final List<String> roles;
  final bool emailVerified;

  bool get isAdmin => roles.contains('ADMIN');

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  @override
  List<Object?> get props => [id, email, name, avatar, phone, bio, university, city, roles, emailVerified];
}
