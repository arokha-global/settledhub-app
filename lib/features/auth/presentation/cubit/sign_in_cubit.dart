import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/login_code_models.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

enum SignInStep { identifier, code, name, contact, consent }

/// A follow-up the error banner offers.
enum SignInHint { useEmailInstead, signInWithContactEmail }

const Duration kResendCooldown = Duration(seconds: 60);
const int kNameMax = 100;

class SignInOutcome extends Equatable {
  const SignInOutcome(this.user, {required this.isNewAccount});
  final UserEntity user;
  final bool isNewAccount;

  @override
  List<Object?> get props => [user, isNewAccount];
}

class SignInState extends Equatable {
  const SignInState({
    this.step = SignInStep.identifier,
    this.identifier = '',
    this.countryCode = '+91',
    this.challenge,
    this.resendAt,
    this.signup,
    this.name = '',
    this.contactEmail = '',
    this.contactPhone = '',
    this.contactCountryCode = '+91',
    this.contactDone = false,
    this.consent = false,
    this.busy = false,
    this.error,
    this.hint,
    this.notice,
    this.outcome,
  });

  final SignInStep step;
  final String identifier;
  final String countryCode;
  final LoginCodeChallenge? challenge;
  final DateTime? resendAt;
  final PendingSignup? signup;
  final String name;
  final String contactEmail;
  final String contactPhone;
  final String contactCountryCode;
  final bool contactDone;
  final bool consent;
  final bool busy;
  final String? error;
  final SignInHint? hint;
  final String? notice;
  final SignInOutcome? outcome;

  bool get showCountryPicker => Identifiers.needsCountryCode(identifier);

  /// Signed up with a mobile number, so the contact step asks for a (required) email.
  bool get signupByPhone => signup?.identifierType == IdentifierType.phone;

  SignInState copyWith({
    SignInStep? step,
    String? identifier,
    String? countryCode,
    LoginCodeChallenge? challenge,
    bool clearChallenge = false,
    DateTime? resendAt,
    PendingSignup? signup,
    bool clearSignup = false,
    String? name,
    String? contactEmail,
    String? contactPhone,
    String? contactCountryCode,
    bool? contactDone,
    bool? consent,
    bool? busy,
    String? error,
    SignInHint? hint,
    String? notice,
    bool clearMessages = false,
    SignInOutcome? outcome,
  }) => SignInState(
    step: step ?? this.step,
    identifier: identifier ?? this.identifier,
    countryCode: countryCode ?? this.countryCode,
    challenge: clearChallenge ? null : (challenge ?? this.challenge),
    resendAt: resendAt ?? this.resendAt,
    signup: clearSignup ? null : (signup ?? this.signup),
    name: name ?? this.name,
    contactEmail: contactEmail ?? this.contactEmail,
    contactPhone: contactPhone ?? this.contactPhone,
    contactCountryCode: contactCountryCode ?? this.contactCountryCode,
    contactDone: contactDone ?? this.contactDone,
    consent: consent ?? this.consent,
    busy: busy ?? this.busy,
    error: clearMessages ? error : (error ?? this.error),
    hint: clearMessages ? hint : (hint ?? this.hint),
    notice: clearMessages ? notice : (notice ?? this.notice),
    outcome: outcome ?? this.outcome,
  );

  @override
  List<Object?> get props => [
    step,
    identifier,
    countryCode,
    challenge,
    resendAt,
    signup,
    name,
    contactEmail,
    contactPhone,
    contactCountryCode,
    contactDone,
    consent,
    busy,
    error,
    hint,
    notice,
    outcome,
  ];
}

/// Sign in or sign up with a code sent by email or WhatsApp. New accounts answer
/// one question per step; the answers survive an expired sign-up token.
class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._repo, {DateTime Function()? clock, String initialIdentifier = ''})
    : _clock = clock ?? DateTime.now,
      super(SignInState(identifier: initialIdentifier));

  final AuthRepository _repo;
  final DateTime Function() _clock;

  void _fail(String message, {SignInStep? step, SignInHint? hint}) =>
      emit(state.copyWith(busy: false, step: step, clearMessages: true, error: message, hint: hint));

  void setIdentifier(String v) => emit(state.copyWith(identifier: v, clearMessages: true));

  void setCountryCode(String v) => emit(state.copyWith(countryCode: v));

  void useEmailInstead() => emit(state.copyWith(step: SignInStep.identifier, identifier: '', clearMessages: true));

  /// DUPLICATE_EMAIL: start again with the email that already has an account.
  void signInWithContactEmail() => emit(
    state.copyWith(
      step: SignInStep.identifier,
      identifier: state.contactEmail.trim(),
      clearChallenge: true,
      clearSignup: true,
      clearMessages: true,
    ),
  );

  Future<void> requestCode() => _send(resend: false);

  Future<void> resendCode() async {
    final at = state.resendAt;
    if (at != null && _clock().isBefore(at)) return;
    await _send(resend: true);
  }

  Future<void> _send({required bool resend}) async {
    if (state.busy) return;
    final invalid = Identifiers.identifierError(state.identifier);
    if (invalid != null) return _fail(invalid);
    emit(state.copyWith(busy: true, clearMessages: true, notice: resend ? null : state.notice));
    try {
      final challenge = await _repo.requestLoginCode(
        identifier: state.identifier.trim(),
        countryCode: state.showCountryPicker ? state.countryCode : null,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          busy: false,
          step: SignInStep.code,
          challenge: challenge,
          resendAt: _clock().add(kResendCooldown),
          clearMessages: true,
          notice: resend ? 'We sent you a new code.' : null,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      final code = e is ApiException ? e.code : null;
      final status = e is ApiException ? e.statusCode : null;
      if (code == 'TOO_MANY_REQUESTS' || status == 429) {
        final wait = e is ApiException && e.retryAfterSeconds != null
            ? Duration(seconds: e.retryAfterSeconds!)
            : kResendCooldown;
        emit(state.copyWith(resendAt: _clock().add(wait)));
        return _fail('Too many codes asked for. Please wait ${_waitText(wait)} and try again.');
      }
      switch (code) {
        case 'INVALID_IDENTIFIER':
          return _fail('Enter a valid email address or mobile number.', step: SignInStep.identifier);
        case 'NOT_ON_WHATSAPP':
          return _fail(
            "This number isn't on WhatsApp, so we can't send it a code. Use your email address instead.",
            step: SignInStep.identifier,
            hint: SignInHint.useEmailInstead,
          );
        case 'WHATSAPP_UNAVAILABLE':
          return _fail(
            "We can't send codes on WhatsApp right now. Please use your email address instead.",
            step: SignInStep.identifier,
            hint: SignInHint.useEmailInstead,
          );
        case 'CODE_NOT_SENT':
          return _fail("We couldn't send your code. Please try again in a moment.");
      }
      _fail(_generic(e));
    }
  }

  void changeIdentifier() =>
      emit(state.copyWith(step: SignInStep.identifier, clearChallenge: true, clearMessages: true));

  Future<void> verifyCode(String code) async {
    final challenge = state.challenge;
    if (state.busy || challenge == null) return;
    final digits = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(digits)) return _fail('Enter the 6-digit code.');
    emit(state.copyWith(busy: true, clearMessages: true));
    try {
      final result = await _repo.verifyLoginCode(requestId: challenge.requestId, code: digits);
      if (isClosed) return;
      if (result.user != null) {
        return emit(
          state.copyWith(busy: false, clearMessages: true, outcome: SignInOutcome(result.user!, isNewAccount: false)),
        );
      }
      final resuming = state.name.isNotEmpty;
      emit(state.copyWith(busy: false, signup: result.signup, clearMessages: true));
      if (!resuming) return emit(state.copyWith(step: SignInStep.name));
      final next = _firstIncompleteStep();
      emit(state.copyWith(step: next ?? SignInStep.consent));
      if (next == null) await completeSignup();
    } catch (e) {
      if (isClosed) return;
      if (e is ApiException && e.code == 'INVALID_CODE') {
        return _fail('That code is wrong or has expired. Check it and try again, or send a new code.');
      }
      _fail(_generic(e));
    }
  }

  void setName(String v) => emit(state.copyWith(name: v, clearMessages: true));

  void submitName() {
    final error = nameError(state.name);
    if (error != null) return _fail(error);
    emit(state.copyWith(step: SignInStep.contact, clearMessages: true));
  }

  void setContactEmail(String v) => emit(state.copyWith(contactEmail: v, clearMessages: true));

  void setContactPhone(String v) => emit(state.copyWith(contactPhone: v, clearMessages: true));

  void setContactCountryCode(String v) => emit(state.copyWith(contactCountryCode: v));

  void submitContact() {
    final error = contactError(state);
    if (error != null) return _fail(error);
    emit(state.copyWith(step: SignInStep.consent, contactDone: true, clearMessages: true));
  }

  /// Email sign-ups only: mobile number is optional.
  void skipContact() {
    if (state.signupByPhone) return;
    emit(state.copyWith(step: SignInStep.consent, contactPhone: '', contactDone: true, clearMessages: true));
  }

  void setConsent(bool v) => emit(state.copyWith(consent: v, clearMessages: true));

  Future<void> completeSignup() async {
    final signup = state.signup;
    if (state.busy || signup == null) return;
    if (!state.consent) return _fail('Please accept the Terms and Privacy Policy to continue.');
    emit(state.copyWith(busy: true, clearMessages: true));
    try {
      final user = await _repo.completeSignup(_details(signup));
      if (isClosed) return;
      emit(state.copyWith(busy: false, clearMessages: true, outcome: SignInOutcome(user, isNewAccount: true)));
    } catch (e) {
      if (isClosed) return;
      switch (e is ApiException ? e.code : null) {
        case 'SIGNUP_EXPIRED':
          return emit(
            state.copyWith(
              busy: false,
              step: SignInStep.identifier,
              clearChallenge: true,
              clearSignup: true,
              clearMessages: true,
              notice: 'That took a little while, so we need a fresh code. Your answers are saved.',
            ),
          );
        case 'INVALID_NAME':
          return _fail('Enter your full name (2 to $kNameMax characters).', step: SignInStep.name);
        case 'EMAIL_REQUIRED':
          return _fail('Enter your email address to finish signing up.', step: SignInStep.contact);
        case 'INVALID_PHONE':
          return _fail(
            "That mobile number doesn't look right. Check it, or skip this step.",
            step: SignInStep.contact,
          );
        case 'DUPLICATE_EMAIL':
          return _fail(
            'That email already has a SettledHub account. Sign in with that email instead.',
            step: SignInStep.contact,
            hint: SignInHint.signInWithContactEmail,
          );
        case 'PHONE_IN_USE':
          return _fail(
            'That mobile number is already linked to another account. Use a different number, or skip this step.',
            step: SignInStep.contact,
          );
        case 'CONSENT_REQUIRED':
          return _fail('Please accept the Terms and Privacy Policy to continue.', step: SignInStep.consent);
      }
      _fail(_generic(e));
    }
  }

  SignupDetails _details(PendingSignup signup) {
    final byPhone = signup.identifierType == IdentifierType.phone;
    final phone = state.contactPhone.trim();
    final sendPhone = !byPhone && phone.isNotEmpty;
    return SignupDetails(
      signupToken: signup.signupToken,
      name: state.name.trim(),
      contactEmail: byPhone ? state.contactEmail.trim() : null,
      contactPhone: sendPhone ? phone : null,
      contactCountryCode: sendPhone && !phone.startsWith('+') ? state.contactCountryCode : null,
    );
  }

  SignInStep? _firstIncompleteStep() {
    if (nameError(state.name) != null) return SignInStep.name;
    if (!state.contactDone || contactError(state) != null) return SignInStep.contact;
    if (!state.consent) return SignInStep.consent;
    return null;
  }

  /// Android back / the back arrow. Returns false on the first step.
  bool back() {
    final previous = switch (state.step) {
      SignInStep.identifier => null,
      SignInStep.code || SignInStep.name => SignInStep.identifier,
      SignInStep.contact => SignInStep.name,
      SignInStep.consent => SignInStep.contact,
    };
    if (previous == null || state.busy) return false;
    final restart = previous == SignInStep.identifier;
    emit(state.copyWith(step: previous, clearChallenge: restart, clearSignup: restart, clearMessages: true));
    return true;
  }

  static String? nameError(String v) {
    final s = v.trim();
    if (s.isEmpty) return 'Enter your full name.';
    if (s.length < 2) return 'Your name needs at least 2 characters.';
    if (s.length > kNameMax) return 'Keep your name under $kNameMax characters.';
    return null;
  }

  static String? contactError(SignInState s) {
    if (s.signupByPhone) return Identifiers.emailError(s.contactEmail);
    if (s.contactPhone.trim().isEmpty) return null;
    return Identifiers.phoneError(s.contactPhone);
  }

  static String _generic(Object e) => e is ApiException ? e.message : 'Something went wrong. Please try again.';
}

String _waitText(Duration wait) {
  if (wait.inSeconds <= 90) return 'a minute';
  final minutes = (wait.inSeconds / 60).ceil();
  return '$minutes minutes';
}
