import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/onboarding/data/onboarding_models.dart';
import 'package:settledhub_app/features/onboarding/data/onboarding_repository.dart';
import 'package:settledhub_app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:settledhub_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:settledhub_app/features/platform_settings/data/public_settings.dart';
import 'package:settledhub_app/features/platform_settings/data/settings_repository.dart';
import 'package:settledhub_app/features/platform_settings/presentation/public_settings_cubit.dart';

class _MockRepo extends Mock implements OnboardingRepository {}

class _MockSettingsRepo extends Mock implements SettingsRepository {}

final _today = DateTime(2026, 12, 12);

OnboardingCubit _cubit(_MockRepo repo, {OnboardingStep? startAt}) =>
    OnboardingCubit(repository: repo, clock: () => _today, startAt: startAt);

void main() {
  late _MockRepo repo;
  setUp(() {
    repo = _MockRepo();
    when(() => repo.fetch()).thenAnswer((_) async => const OnboardingProfile());
    when(() => repo.save(any())).thenAnswer((_) async => OnboardingProfile(completedAt: _today));
  });

  group('OnboardingProfile', () {
    test('reads users/me, ignoring unknown interests', () {
      final p = OnboardingProfile.fromJson({
        'university': 'University of Leeds',
        'city': 'Leeds',
        'arrivalDate': '2027-01-10T12:00:00.000Z',
        'interests': ['accommodation', 'unknown', 'loans'],
        'onboardingCompletedAt': '2026-12-11T09:00:00.000Z',
      });
      expect(p.interests, [UserInterest.accommodation, UserInterest.loans]);
      expect(p.completed, isTrue);
      expect(const OnboardingProfile().completed, isFalse);
    });
  });

  group('validation (website messages)', () {
    test('each field', () {
      const empty = OnboardingValues();
      expect(empty.errorFor(OnboardingField.university, _today), 'Enter your university.');
      expect(empty.errorFor(OnboardingField.city, _today), 'Enter the city you will live in.');
      expect(empty.errorFor(OnboardingField.arrivalDate, _today), isNull, reason: 'arrival date is optional');
      expect(empty.errorFor(OnboardingField.interests, _today), 'Pick at least one thing you need help with.');
      expect(
        OnboardingValues(arrivalDate: DateTime(2021, 12, 11)).errorFor(OnboardingField.arrivalDate, _today),
        'Choose a date within the last 5 years.',
      );
      expect(
        OnboardingValues(arrivalDate: DateTime(2028, 12, 13)).errorFor(OnboardingField.arrivalDate, _today),
        'Choose a date within the next 2 years.',
      );
      expect(
        OnboardingValues(university: 'x' * 201).errorFor(OnboardingField.university, _today),
        'Keep it under 200 characters.',
      );
    });

    test('payload sends only valid answers', () {
      final v = OnboardingValues(
        university: '  University of Leeds ',
        arrivalDate: DateTime(2027, 1, 10),
        interests: const [UserInterest.events],
      );
      expect(v.toPayload(_today, completed: true), {
        'university': 'University of Leeds',
        'arrivalDate': '2027-01-10T12:00:00.000Z',
        'interests': ['events'],
        'completed': true,
      });
      expect(const OnboardingValues().toPayload(_today, completed: false), isEmpty);
    });
  });

  group('OnboardingCubit', () {
    test('one question per step: Next stops on errors, then walks the steps', () async {
      final c = _cubit(repo);
      await c.load();
      c.next();
      expect(c.state.step, OnboardingStep.university);
      expect(c.state.errors.keys, {OnboardingField.university});

      c.setUniversity('Some Other University');
      expect(c.state.errors, isEmpty);
      c.next();
      expect(c.state.step, OnboardingStep.city);
      expect(c.state.values.city, isEmpty);
      c.next();
      expect(c.state.errors.keys, {OnboardingField.city});
      c.setCity('Birmingham');
      c.next();
      expect(c.state.step, OnboardingStep.arrival);
      c.next();
      expect(c.state.step, OnboardingStep.interests, reason: 'arrival date can be skipped');
      c.toggleInterest(UserInterest.marketplace);
      c.next();
      expect(c.state.step, OnboardingStep.review);
      c.back();
      expect(c.state.step, OnboardingStep.interests);
    });

    test('a known university fills in its city', () async {
      final c = _cubit(repo);
      await c.load();
      c.setUniversity('aston university');
      c.next();
      expect(c.state.step, OnboardingStep.city);
      expect(c.state.values.city, 'Birmingham');
      c.setCity('Coventry');
      c.back();
      c.next();
      expect(c.state.values.city, 'Coventry', reason: 'never overwrites an answer');
    });

    test('study links still open the university step', () {
      expect(OnboardingStep.fromQuery('study'), OnboardingStep.university);
      expect(OnboardingStep.fromQuery('city'), OnboardingStep.city);
    });

    test('editing from the summary returns to it', () async {
      final c = _cubit(repo);
      await c.load();
      c
        ..setUniversity('Aston University')
        ..setCity('Birmingham')
        ..setArrival(DateTime(2027, 1, 5))
        ..toggleInterest(UserInterest.events);
      c.edit(OnboardingStep.city);
      c.next();
      expect(c.state.step, OnboardingStep.review);
    });

    test('Finish with gaps opens the first incomplete step', () async {
      final c = _cubit(repo);
      await c.load();
      c
        ..setUniversity('Aston University')
        ..setCity('Birmingham');
      c.edit(OnboardingStep.review);
      await c.finish();
      expect(c.state.step, OnboardingStep.interests);
      expect(c.state.errors.keys, {OnboardingField.interests});
      verifyNever(() => repo.save(any()));
    });

    test('Finish saves everything and welcomes the student', () async {
      final c = _cubit(repo);
      await c.load();
      c
        ..setUniversity('Aston University')
        ..setCity('Birmingham')
        ..setArrival(DateTime(2027, 1, 5))
        ..toggleInterest(UserInterest.events);
      await c.finish();
      final body = verify(() => repo.save(captureAny())).captured.single as Map<String, dynamic>;
      expect(body['completed'], isTrue);
      expect(body['city'], 'Birmingham');
      expect(c.state.status, OnboardingStatus.done);
      expect(c.state.message, 'You are all set. Welcome to SettledHub!');
    });

    test('Skip marks it done and keeps valid answers', () async {
      final c = _cubit(repo);
      await c.load();
      c.setCity('Leeds');
      await c.skip();
      final body = verify(() => repo.save(captureAny())).captured.single as Map<String, dynamic>;
      expect(body, {'city': 'Leeds', 'completed': true});
      expect(c.state.message, 'No problem. You can finish your profile any time from your overview.');
    });

    test('a failed save keeps the answers and shows the error', () async {
      when(() => repo.save(any())).thenThrow(Exception('offline'));
      final c = _cubit(repo);
      await c.load();
      c.setCity('Leeds');
      await c.skip();
      expect(c.state.status, OnboardingStatus.ready);
      expect(c.state.values.city, 'Leeds');
      expect(c.state.message, contains('offline'));
      expect(c.state.saving, isNull);
    });

    test('opening a step from the profile edits saved answers', () async {
      when(() => repo.fetch()).thenAnswer(
        (_) async => OnboardingProfile(city: 'Leeds', interests: const [UserInterest.loans], completedAt: _today),
      );
      final c = _cubit(repo, startAt: OnboardingStep.interests);
      await c.load();
      expect(c.state.step, OnboardingStep.interests);
      expect(c.state.editing, isTrue);
      expect(c.state.fromReview, isTrue);
      expect(c.state.values.city, 'Leeds');
    });
  });

  testWidgets('interests hide switched-off and hidden modules', (tester) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final settings = PublicSettings.fromJson({
      'modules': {'events': false},
    });
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => PublicSettingsCubit(repository: _MockSettingsRepo(), initial: settings),
        child: MaterialApp(
          theme: AppTheme.light,
          home: OnboardingPage(cubit: _cubit(repo, startAt: OnboardingStep.interests)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Welcome to SettledHub! Answer a few quick questions'), findsOneWidget);
    expect(find.text('What do you need help with?'), findsOneWidget);
    expect(find.text('Accommodation'), findsOneWidget);
    expect(find.text('Money guides'), findsOneWidget);
    expect(find.text('Events'), findsNothing);
    expect(find.text('Jobs'), findsNothing);
    expect(find.text('Back to summary'), findsOneWidget);
  });
}
