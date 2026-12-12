import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';
import '../../domain/entities/user_entity.dart';

enum LoginChannel { whatsapp, email }

enum IdentifierType { phone, email }

class CountryDialCode {
  const CountryDialCode(this.name, this.code);
  final String name;
  final String code;
}

const CountryDialCode kDefaultCountry = CountryDialCode('India', '+91');

const List<CountryDialCode> kCountryDialCodes = [
  kDefaultCountry,
  CountryDialCode('United Kingdom', '+44'),
  CountryDialCode('Ireland', '+353'),
  CountryDialCode('United States / Canada', '+1'),
  CountryDialCode('United Arab Emirates', '+971'),
  CountryDialCode('Saudi Arabia', '+966'),
  CountryDialCode('Pakistan', '+92'),
  CountryDialCode('Bangladesh', '+880'),
  CountryDialCode('Sri Lanka', '+94'),
  CountryDialCode('Nepal', '+977'),
  CountryDialCode('Nigeria', '+234'),
  CountryDialCode('Ghana', '+233'),
  CountryDialCode('Kenya', '+254'),
  CountryDialCode('China', '+86'),
  CountryDialCode('Hong Kong', '+852'),
  CountryDialCode('Malaysia', '+60'),
  CountryDialCode('Singapore', '+65'),
  CountryDialCode('Vietnam', '+84'),
  CountryDialCode('Australia', '+61'),
];

final RegExp _phoneChars = RegExp(r'^\+?[\d\s\-().]+$');
final RegExp _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

class Identifiers {
  Identifiers._();

  static bool looksLikePhone(String raw) {
    final v = raw.trim();
    return v.isNotEmpty && !v.contains('@') && _phoneChars.hasMatch(v) && RegExp(r'\d').hasMatch(v);
  }

  static bool needsCountryCode(String raw) => looksLikePhone(raw) && !raw.trim().startsWith('+');

  static String digits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  static String? emailError(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return 'Enter your email address.';
    if (!_emailRe.hasMatch(v) || v.length > 254) return 'Enter a valid email address.';
    return null;
  }

  static String? phoneError(String raw) {
    final d = digits(raw);
    if (d.isEmpty) return 'Enter your mobile number.';
    if (d.length < 7 || d.length > 15) return 'Enter a valid mobile number.';
    return null;
  }

  static String? identifierError(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return 'Enter your email or mobile number.';
    if (v.contains('@')) return emailError(v);
    if (looksLikePhone(v)) return phoneError(v);
    return 'Enter a valid email address or mobile number.';
  }
}

/// `POST /auth/login-code/request` response.
class LoginCodeChallenge extends Equatable {
  const LoginCodeChallenge({
    required this.requestId,
    required this.channel,
    required this.sentTo,
    required this.isNewAccount,
    this.expiresInMinutes = 5,
  });

  factory LoginCodeChallenge.fromJson(Map<String, dynamic> json) => LoginCodeChallenge(
    requestId: J.str(json['requestId']),
    channel: J.str(json['channel']).toUpperCase() == 'WHATSAPP' ? LoginChannel.whatsapp : LoginChannel.email,
    sentTo: J.str(json['sentTo']),
    isNewAccount: J.boolean(json['isNewAccount']),
    expiresInMinutes: J.integer(json['expiresInMinutes'], 5),
  );

  final String requestId;
  final LoginChannel channel;
  final String sentTo;
  final bool isNewAccount;
  final int expiresInMinutes;

  @override
  List<Object?> get props => [requestId, channel, sentTo, isNewAccount, expiresInMinutes];
}

/// A verified code for an identifier with no account yet.
class PendingSignup extends Equatable {
  const PendingSignup({required this.signupToken, required this.identifierType, required this.identifier});

  factory PendingSignup.fromJson(Map<String, dynamic> json) => PendingSignup(
    signupToken: J.str(json['signupToken']),
    identifierType: J.str(json['identifierType']).toUpperCase() == 'PHONE' ? IdentifierType.phone : IdentifierType.email,
    identifier: J.str(json['identifier']),
  );

  final String signupToken;
  final IdentifierType identifierType;
  final String identifier;

  @override
  List<Object?> get props => [signupToken, identifierType, identifier];
}

/// `login-code/verify`: either signed in ([user]) or a sign-up to finish ([signup]).
class LoginCodeResult extends Equatable {
  const LoginCodeResult.signedIn(UserEntity this.user) : signup = null;
  const LoginCodeResult.newAccount(PendingSignup this.signup) : user = null;

  final UserEntity? user;
  final PendingSignup? signup;

  @override
  List<Object?> get props => [user, signup];
}

class SignupDetails extends Equatable {
  const SignupDetails({
    required this.signupToken,
    required this.name,
    this.contactEmail,
    this.contactPhone,
    this.contactCountryCode,
  });

  final String signupToken;
  final String name;
  final String? contactEmail;
  final String? contactPhone;
  final String? contactCountryCode;

  Map<String, dynamic> toJson() => {
    'signupToken': signupToken,
    'name': name,
    'contactEmail': ?contactEmail,
    'contactPhone': ?contactPhone,
    'contactCountryCode': ?contactCountryCode,
    'consentAccepted': true,
  };

  @override
  List<Object?> get props => [signupToken, name, contactEmail, contactPhone, contactCountryCode];
}
