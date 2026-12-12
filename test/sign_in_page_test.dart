import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/features/auth/data/models/login_code_models.dart';
import 'package:settledhub_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:settledhub_app/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:settledhub_app/features/auth/presentation/pages/login_page.dart';

import 'helpers/signed_out.dart';

class _MockRepo extends Mock implements AuthRepository {}

void main() {
  testWidgets('mobile sign-up: country picker, WhatsApp code page, then one question per page', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repo = _MockRepo();
    when(() => repo.requestLoginCode(identifier: '98765 43210', countryCode: '+91')).thenAnswer(
      (_) async => const LoginCodeChallenge(
        requestId: 'req',
        channel: LoginChannel.whatsapp,
        sentTo: '+91 •••••3210',
        isNewAccount: true,
      ),
    );
    when(() => repo.verifyLoginCode(requestId: 'req', code: '123456')).thenAnswer(
      (_) async => const LoginCodeResult.newAccount(
        PendingSignup(signupToken: 'tok', identifierType: IdentifierType.phone, identifier: '919876543210'),
      ),
    );

    await tester.pumpWidget(signedOutApp(LoginPage(cubit: SignInCubit(repo))));
    expect(find.text('Sign in or sign up'), findsOneWidget);
    expect(find.text('Password'), findsNothing);
    expect(find.text('Forgot your password?'), findsNothing);
    expect(find.text('+91'), findsNothing);

    await tester.enterText(find.byKey(const Key('signin-identifier')), '98765 43210');
    await tester.pump();
    expect(find.text('+91'), findsOneWidget);
    expect(find.text("We'll send your code on WhatsApp."), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your code'), findsOneWidget);
    expect(find.text('Sent to +91 •••••3210 on WhatsApp'), findsOneWidget);
    expect(find.textContaining('Resend in'), findsOneWidget);
    final code = tester.widget<TextField>(find.byKey(const Key('signin-code')));
    expect(code.autofillHints, contains(AutofillHints.oneTimeCode));

    await tester.enterText(find.byKey(const Key('signin-code')), '123456');
    await tester.pumpAndSettle();
    expect(find.text("What's your name?"), findsOneWidget);

    await tester.enterText(find.byKey(const Key('signup-name')), 'Asha Patel');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text("What's your email?"), findsOneWidget);
    expect(find.byKey(const Key('signup-skip')), findsNothing);

    await tester.enterText(find.byKey(const Key('signup-email')).last, 'asha@uni.ac.uk');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('One last thing'), findsOneWidget);
    final create = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Create account'));
    expect(create.onPressed, isNull);

    await tester.tap(find.byKey(const Key('signup-consent')));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Create account')).onPressed, isNotNull);
  });
}
