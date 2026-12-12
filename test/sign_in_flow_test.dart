import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/features/auth/data/models/login_code_models.dart';
import 'package:settledhub_app/features/auth/domain/entities/user_entity.dart';
import 'package:settledhub_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:settledhub_app/features/auth/presentation/cubit/sign_in_cubit.dart';

class _MockRepo extends Mock implements AuthRepository {}

const _user = UserEntity(id: 'u1', email: 'asha@uni.ac.uk', name: 'Asha Patel');

const _emailChallenge = LoginCodeChallenge(
  requestId: 'req-1',
  channel: LoginChannel.email,
  sentTo: 'as••@uni.ac.uk',
  isNewAccount: true,
);

const _phoneChallenge = LoginCodeChallenge(
  requestId: 'req-2',
  channel: LoginChannel.whatsapp,
  sentTo: '+91 •••••3210',
  isNewAccount: true,
);

const _emailSignup = PendingSignup(
  signupToken: 'tok-email',
  identifierType: IdentifierType.email,
  identifier: 'asha@uni.ac.uk',
);

const _phoneSignup = PendingSignup(
  signupToken: 'tok-phone',
  identifierType: IdentifierType.phone,
  identifier: '919876543210',
);

ApiException _err(String code, int status) => ApiException('backend text', statusCode: status, code: code);

void main() {
  late _MockRepo repo;
  late DateTime now;

  SignInCubit cubit() => SignInCubit(repo, clock: () => now);

  setUpAll(() => registerFallbackValue(const SignupDetails(signupToken: '', name: '')));

  setUp(() {
    repo = _MockRepo();
    now = DateTime(2026, 12, 12, 10);
  });

  group('Identifiers', () {
    test('tells phones from emails and when a country code is needed', () {
      expect(Identifiers.looksLikePhone('98765 43210'), isTrue);
      expect(Identifiers.looksLikePhone('+44 7700 900123'), isTrue);
      expect(Identifiers.needsCountryCode('+44 7700 900123'), isFalse);
      expect(Identifiers.needsCountryCode('(0)7700-900123'), isTrue);
      expect(Identifiers.looksLikePhone('asha@uni.ac.uk'), isFalse);
      expect(Identifiers.looksLikePhone('asha'), isFalse);
      expect(Identifiers.identifierError(''), 'Enter your email or mobile number.');
      expect(Identifiers.identifierError('asha'), 'Enter a valid email address or mobile number.');
      expect(Identifiers.identifierError('asha@uni'), 'Enter a valid email address.');
      expect(Identifiers.identifierError('12345'), 'Enter a valid mobile number.');
      expect(Identifiers.identifierError(' asha@uni.ac.uk '), isNull);
    });

    test('parses the contract responses', () {
      expect(
        LoginCodeChallenge.fromJson({
          'requestId': 'r',
          'channel': 'WHATSAPP',
          'sentTo': '+91 •••••3210',
          'isNewAccount': false,
          'expiresInMinutes': 5,
        }),
        const LoginCodeChallenge(
          requestId: 'r',
          channel: LoginChannel.whatsapp,
          sentTo: '+91 •••••3210',
          isNewAccount: false,
        ),
      );
      expect(
        PendingSignup.fromJson({'signupToken': 't', 'identifierType': 'PHONE', 'identifier': '919876543210'}),
        const PendingSignup(signupToken: 't', identifierType: IdentifierType.phone, identifier: '919876543210'),
      );
    });

    test('sign-up body sends consent and only the given contact', () {
      expect(const SignupDetails(signupToken: 't', name: 'Asha', contactEmail: 'a@b.co').toJson(), {
        'signupToken': 't',
        'name': 'Asha',
        'contactEmail': 'a@b.co',
        'consentAccepted': true,
      });
    });
  });

  group('requesting a code', () {
    test('invalid input never reaches the server', () async {
      final c = cubit()..setIdentifier('nope');
      await c.requestCode();
      expect(c.state.error, 'Enter a valid email address or mobile number.');
      verifyNever(() => repo.requestLoginCode(identifier: any(named: 'identifier'), countryCode: any(named: 'countryCode')));
    });

    test('email: no country code; moves to the code step with a 60 s resend wait', () async {
      when(() => repo.requestLoginCode(identifier: 'asha@uni.ac.uk')).thenAnswer((_) async => _emailChallenge);
      final c = cubit()..setIdentifier(' asha@uni.ac.uk ');
      expect(c.state.showCountryPicker, isFalse);
      await c.requestCode();
      expect(c.state.step, SignInStep.code);
      expect(c.state.challenge, _emailChallenge);
      expect(c.state.resendAt, now.add(const Duration(seconds: 60)));
    });

    test('mobile without +: sends the picked country code (default +91)', () async {
      when(
        () => repo.requestLoginCode(identifier: '98765 43210', countryCode: '+91'),
      ).thenAnswer((_) async => _phoneChallenge);
      final c = cubit()..setIdentifier('98765 43210');
      expect(c.state.showCountryPicker, isTrue);
      await c.requestCode();
      expect(c.state.step, SignInStep.code);

      c.changeIdentifier();
      expect(c.state.step, SignInStep.identifier);
      expect(c.state.challenge, isNull);
      c
        ..setCountryCode('+44')
        ..setIdentifier('07700 900123');
      when(
        () => repo.requestLoginCode(identifier: '07700 900123', countryCode: '+44'),
      ).thenAnswer((_) async => _phoneChallenge);
      await c.requestCode();
      verify(() => repo.requestLoginCode(identifier: '07700 900123', countryCode: '+44')).called(1);
    });

    test('mobile with +: no country code', () async {
      when(() => repo.requestLoginCode(identifier: '+447700900123')).thenAnswer((_) async => _phoneChallenge);
      final c = cubit()..setIdentifier('+447700900123');
      await c.requestCode();
      expect(c.state.step, SignInStep.code);
    });

    for (final (code, status, message, hint) in [
      ('INVALID_IDENTIFIER', 400, 'Enter a valid email address or mobile number.', null),
      (
        'NOT_ON_WHATSAPP',
        400,
        "This number isn't on WhatsApp, so we can't send it a code. Use your email address instead.",
        SignInHint.useEmailInstead,
      ),
      (
        'WHATSAPP_UNAVAILABLE',
        503,
        "We can't send codes on WhatsApp right now. Please use your email address instead.",
        SignInHint.useEmailInstead,
      ),
      ('CODE_NOT_SENT', 503, "We couldn't send your code. Please try again in a moment.", null),
      ('TOO_MANY_REQUESTS', 429, 'Too many codes asked for. Please wait a minute and try again.', null),
    ]) {
      test('$code shows a friendly message', () async {
        when(
          () => repo.requestLoginCode(identifier: any(named: 'identifier'), countryCode: any(named: 'countryCode')),
        ).thenThrow(_err(code, status));
        final c = cubit()..setIdentifier('98765 43210');
        await c.requestCode();
        expect(c.state.step, SignInStep.identifier);
        expect(c.state.busy, isFalse);
        expect(c.state.error, message);
        expect(c.state.hint, hint);
      });
    }

    test('TOO_MANY_REQUESTS uses the server wait time', () async {
      when(
        () => repo.requestLoginCode(identifier: any(named: 'identifier'), countryCode: any(named: 'countryCode')),
      ).thenThrow(ApiException('wait', statusCode: 429, code: 'TOO_MANY_REQUESTS', retryAfterSeconds: 1500));
      final c = cubit()..setIdentifier('98765 43210');
      await c.requestCode();
      expect(c.state.error, 'Too many codes asked for. Please wait 25 minutes and try again.');
      expect(c.state.resendAt, now.add(const Duration(seconds: 1500)));
    });

    test('"Use my email" clears the number', () async {
      when(
        () => repo.requestLoginCode(identifier: any(named: 'identifier'), countryCode: any(named: 'countryCode')),
      ).thenThrow(_err('NOT_ON_WHATSAPP', 400));
      final c = cubit()..setIdentifier('98765 43210');
      await c.requestCode();
      c.useEmailInstead();
      expect(c.state.identifier, isEmpty);
      expect(c.state.error, isNull);
    });

    test('resend waits 60 s, then sends again', () async {
      when(() => repo.requestLoginCode(identifier: 'asha@uni.ac.uk')).thenAnswer((_) async => _emailChallenge);
      final c = cubit()..setIdentifier('asha@uni.ac.uk');
      await c.requestCode();
      now = now.add(const Duration(seconds: 30));
      await c.resendCode();
      verify(() => repo.requestLoginCode(identifier: 'asha@uni.ac.uk')).called(1);
      now = now.add(const Duration(seconds: 31));
      await c.resendCode();
      verify(() => repo.requestLoginCode(identifier: 'asha@uni.ac.uk')).called(1);
      expect(c.state.notice, 'We sent you a new code.');
      expect(c.state.step, SignInStep.code);
    });
  });

  group('verifying', () {
    Future<SignInCubit> atCode({LoginCodeChallenge challenge = _emailChallenge, String id = 'asha@uni.ac.uk'}) async {
      when(
        () => repo.requestLoginCode(identifier: any(named: 'identifier'), countryCode: any(named: 'countryCode')),
      ).thenAnswer((_) async => challenge);
      final c = cubit()..setIdentifier(id);
      await c.requestCode();
      return c;
    }

    test('an existing account signs straight in', () async {
      when(
        () => repo.verifyLoginCode(requestId: 'req-1', code: '123456'),
      ).thenAnswer((_) async => const LoginCodeResult.signedIn(_user));
      final c = await atCode();
      await c.verifyCode('123456');
      expect(c.state.outcome, const SignInOutcome(_user, isNewAccount: false));
    });

    test('needs six digits', () async {
      final c = await atCode();
      await c.verifyCode('123');
      expect(c.state.error, 'Enter the 6-digit code.');
      verifyNever(() => repo.verifyLoginCode(requestId: any(named: 'requestId'), code: any(named: 'code')));
    });

    test('INVALID_CODE stays on the code step', () async {
      when(
        () => repo.verifyLoginCode(requestId: any(named: 'requestId'), code: any(named: 'code')),
      ).thenThrow(_err('INVALID_CODE', 400));
      final c = await atCode();
      await c.verifyCode('000000');
      expect(c.state.step, SignInStep.code);
      expect(c.state.error, 'That code is wrong or has expired. Check it and try again, or send a new code.');
    });
  });

  group('new accounts, one question per step', () {
    Future<SignInCubit> verified(PendingSignup signup, {String id = 'asha@uni.ac.uk'}) async {
      when(
        () => repo.requestLoginCode(identifier: any(named: 'identifier'), countryCode: any(named: 'countryCode')),
      ).thenAnswer((_) async => signup == _phoneSignup ? _phoneChallenge : _emailChallenge);
      when(
        () => repo.verifyLoginCode(requestId: any(named: 'requestId'), code: any(named: 'code')),
      ).thenAnswer((_) async => LoginCodeResult.newAccount(signup));
      final c = cubit()..setIdentifier(id);
      await c.requestCode();
      await c.verifyCode('123456');
      return c;
    }

    test('email sign-up: name, optional mobile (skip), consent, complete', () async {
      when(() => repo.completeSignup(any())).thenAnswer((_) async => _user);
      final c = await verified(_emailSignup);
      expect(c.state.step, SignInStep.name);

      c.submitName();
      expect(c.state.error, 'Enter your full name.');
      c
        ..setName('  Asha Patel ')
        ..submitName();
      expect(c.state.step, SignInStep.contact);
      expect(c.state.signupByPhone, isFalse);

      c
        ..setContactPhone('123')
        ..submitContact();
      expect(c.state.error, 'Enter a valid mobile number.');
      c.skipContact();
      expect(c.state.step, SignInStep.consent);
      expect(c.state.contactPhone, isEmpty);

      await c.completeSignup();
      expect(c.state.error, 'Please accept the Terms and Privacy Policy to continue.');
      verifyNever(() => repo.completeSignup(any()));

      c.setConsent(true);
      await c.completeSignup();
      final body = verify(() => repo.completeSignup(captureAny())).captured.single as SignupDetails;
      expect(body, const SignupDetails(signupToken: 'tok-email', name: 'Asha Patel'));
      expect(c.state.outcome, const SignInOutcome(_user, isNewAccount: true));
    });

    test('email sign-up with a mobile sends it with the country code', () async {
      when(() => repo.completeSignup(any())).thenAnswer((_) async => _user);
      final c = await verified(_emailSignup);
      c
        ..setName('Asha Patel')
        ..submitName()
        ..setContactCountryCode('+44')
        ..setContactPhone('07700 900123')
        ..submitContact()
        ..setConsent(true);
      await c.completeSignup();
      final body = verify(() => repo.completeSignup(captureAny())).captured.single as SignupDetails;
      expect(body.contactPhone, '07700 900123');
      expect(body.contactCountryCode, '+44');
      expect(body.contactEmail, isNull);
    });

    test('mobile sign-up: email is required and cannot be skipped', () async {
      when(() => repo.completeSignup(any())).thenAnswer((_) async => _user);
      final c = await verified(_phoneSignup, id: '98765 43210');
      c
        ..setName('Asha Patel')
        ..submitName();
      expect(c.state.signupByPhone, isTrue);
      c.skipContact();
      expect(c.state.step, SignInStep.contact);
      c.submitContact();
      expect(c.state.error, 'Enter your email address.');
      c
        ..setContactEmail('asha@uni.ac.uk')
        ..submitContact()
        ..setConsent(true);
      await c.completeSignup();
      final body = verify(() => repo.completeSignup(captureAny())).captured.single as SignupDetails;
      expect(body, const SignupDetails(signupToken: 'tok-phone', name: 'Asha Patel', contactEmail: 'asha@uni.ac.uk'));
    });

    test('back walks the steps; leaving the name step keeps the answers', () async {
      final c = await verified(_emailSignup);
      c
        ..setName('Asha Patel')
        ..submitName()
        ..skipContact();
      expect(c.back(), isTrue);
      expect(c.state.step, SignInStep.contact);
      expect(c.back(), isTrue);
      expect(c.state.step, SignInStep.name);
      expect(c.back(), isTrue);
      expect(c.state.step, SignInStep.identifier);
      expect(c.state.signup, isNull);
      expect(c.state.name, 'Asha Patel');
      expect(c.back(), isFalse);
    });

    test('SIGNUP_EXPIRED asks for a new code, keeps the answers and finishes on its own', () async {
      var calls = 0;
      when(() => repo.completeSignup(any())).thenAnswer((_) async {
        if (calls++ == 0) throw _err('SIGNUP_EXPIRED', 401);
        return _user;
      });
      final c = await verified(_phoneSignup, id: '98765 43210');
      c
        ..setName('Asha Patel')
        ..submitName()
        ..setContactEmail('asha@uni.ac.uk')
        ..submitContact()
        ..setConsent(true);
      await c.completeSignup();
      expect(c.state.step, SignInStep.identifier);
      expect(c.state.identifier, '98765 43210');
      expect(c.state.signup, isNull);
      expect(c.state.notice, contains('Your answers are saved'));
      expect(c.state.name, 'Asha Patel');
      expect(c.state.contactEmail, 'asha@uni.ac.uk');
      expect(c.state.consent, isTrue);

      when(
        () => repo.verifyLoginCode(requestId: any(named: 'requestId'), code: any(named: 'code')),
      ).thenAnswer((_) async => const LoginCodeResult.newAccount(
        PendingSignup(signupToken: 'tok-2', identifierType: IdentifierType.phone, identifier: '919876543210'),
      ));
      await c.requestCode();
      await c.verifyCode('654321');
      final bodies = verify(() => repo.completeSignup(captureAny())).captured.cast<SignupDetails>();
      expect(bodies.last.signupToken, 'tok-2');
      expect(bodies.last.contactEmail, 'asha@uni.ac.uk');
      expect(c.state.outcome, const SignInOutcome(_user, isNewAccount: true));
    });

    test('after SIGNUP_EXPIRED, a skipped mobile is not asked again', () async {
      var calls = 0;
      when(() => repo.completeSignup(any())).thenAnswer((_) async {
        if (calls++ == 0) throw _err('SIGNUP_EXPIRED', 401);
        return _user;
      });
      final c = await verified(_emailSignup);
      c
        ..setName('Asha Patel')
        ..submitName()
        ..skipContact()
        ..setConsent(true);
      await c.completeSignup();
      await c.requestCode();
      await c.verifyCode('654321');
      expect(c.state.outcome?.isNewAccount, isTrue);
    });

    for (final (code, status, step, message) in [
      ('INVALID_NAME', 400, SignInStep.name, 'Enter your full name (2 to 100 characters).'),
      ('EMAIL_REQUIRED', 400, SignInStep.contact, 'Enter your email address to finish signing up.'),
      ('INVALID_PHONE', 400, SignInStep.contact, "That mobile number doesn't look right. Check it, or skip this step."),
      (
        'PHONE_IN_USE',
        409,
        SignInStep.contact,
        'That mobile number is already linked to another account. Use a different number, or skip this step.',
      ),
      ('CONSENT_REQUIRED', 400, SignInStep.consent, 'Please accept the Terms and Privacy Policy to continue.'),
    ]) {
      test('$code goes back to the step to fix', () async {
        when(() => repo.completeSignup(any())).thenThrow(_err(code, status));
        final c = await verified(_emailSignup);
        c
          ..setName('Asha Patel')
          ..submitName()
          ..skipContact()
          ..setConsent(true);
        await c.completeSignup();
        expect(c.state.step, step);
        expect(c.state.error, message);
        expect(c.state.busy, isFalse);
        expect(c.state.signup, isNotNull);
      });
    }

    test('DUPLICATE_EMAIL offers to sign in with that email', () async {
      when(() => repo.completeSignup(any())).thenThrow(_err('DUPLICATE_EMAIL', 409));
      final c = await verified(_phoneSignup, id: '98765 43210');
      c
        ..setName('Asha Patel')
        ..submitName()
        ..setContactEmail('asha@uni.ac.uk')
        ..submitContact()
        ..setConsent(true);
      await c.completeSignup();
      expect(c.state.step, SignInStep.contact);
      expect(c.state.error, 'That email already has a SettledHub account. Sign in with that email instead.');
      expect(c.state.hint, SignInHint.signInWithContactEmail);
      c.signInWithContactEmail();
      expect(c.state.step, SignInStep.identifier);
      expect(c.state.identifier, 'asha@uni.ac.uk');
      expect(c.state.signup, isNull);
    });

    test('a network failure keeps the user on the step with the message', () async {
      when(() => repo.completeSignup(any())).thenThrow(ApiException('No internet connection.'));
      final c = await verified(_emailSignup);
      c
        ..setName('Asha Patel')
        ..submitName()
        ..skipContact()
        ..setConsent(true);
      await c.completeSignup();
      expect(c.state.step, SignInStep.consent);
      expect(c.state.error, 'No internet connection.');
    });
  });
}
