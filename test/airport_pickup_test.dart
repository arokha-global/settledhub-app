import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/app_router.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/features/airport_pickup/data/models/pickup_request.dart';
import 'package:settledhub_app/features/airport_pickup/data/repositories/airport_pickup_repository.dart';
import 'package:settledhub_app/features/airport_pickup/presentation/cubit/pickup_request_cubit.dart';
import 'package:settledhub_app/features/airport_pickup/presentation/pages/pickup_request_page.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';

import 'helpers/signed_out.dart';

class _MockRepo extends Mock implements AirportPickupRepository {}

PickupRequest _valid() => PickupRequest(
  airport: 'LHR',
  arrivalDate: DateTime(2026, 12, 20),
  arrivalTime: '07:45',
  passengers: 2,
  largeBags: 3,
  vehicleType: 'MPV',
  maxBudget: '80',
  passengerName: '  Asha Rao ',
  passengerPhone: '+91 98765 43210',
  airlineName: 'British Airways',
  flightNumber: 'ba123',
  dropOffAddress: '1 Park Lane',
  dropoffCity: 'Leeds',
  dropoffPostcode: 'ls2   9jt',
);

void main() {
  setUpAll(() => registerFallbackValue(const PickupRequest()));

  group('rules from the website form', () {
    test('UK postcodes', () {
      expect(PickupRules.isValidUkPostcode('SW1A 1AA'), isTrue);
      expect(PickupRules.isValidUkPostcode('ls29jt'), isTrue);
      expect(PickupRules.isValidUkPostcode('M1 1AE'), isTrue);
      expect(PickupRules.isValidUkPostcode('12345'), isFalse);
      expect(PickupRules.isValidUkPostcode('SW1A'), isFalse);
      expect(PickupRules.normalisePostcode(' ls2   9jt '), 'LS2 9JT');
    });

    test('flight numbers are 2 letters + 1-4 digits', () {
      expect(PickupRules.isValidFlightNumber('BA123'), isTrue);
      expect(PickupRules.isValidFlightNumber('ek1'), isTrue);
      expect(PickupRules.isValidFlightNumber('BA12345'), isFalse);
      expect(PickupRules.isValidFlightNumber('U2123'), isFalse, reason: 'website rule is letters only');
    });

    test('an empty form shows every required message', () {
      final e = const PickupRequest().validate(now: DateTime(2026, 12, 11));
      expect(e, {
        'passengerName': 'Full name is required',
        'passengerPhone': 'Contact number is required',
        'airlineName': 'Airline name is required',
        'flightNumber': 'Flight number is required',
        'airport': 'Arrival airport is required',
        'arrivalDate': 'Arrival date is required',
        'arrivalTime': 'Arrival time is required',
        'dropOffAddress': 'Full address is required',
        'dropoffCity': 'City is required',
        'dropoffPostcode': 'Postcode is required',
      });
    });

    test('format and range messages', () {
      final e = _valid()
          .copyWith(flightNumber: 'B1', dropoffPostcode: 'nope', arrivalDate: DateTime(2026, 12, 10), passengers: 9)
          .validate(now: DateTime(2026, 12, 11, 9));
      expect(e['flightNumber'], 'Use 2 letters + 1–4 digits (e.g. BA123)');
      expect(e['dropoffPostcode'], 'Enter a valid UK postcode');
      expect(e['arrivalDate'], 'Arrival date must be today or in the future');
      expect(e['passengers'], 'Passengers must be 1–8');
      expect(_valid().copyWith(arrivalDate: DateTime(2026, 12, 11)).validate(now: DateTime(2026, 12, 11, 23)), isEmpty);
    });
  });

  test('request body matches what the website posts', () {
    expect(_valid().toJson(), {
      'passengerName': 'Asha Rao',
      'passengerPhone': '+91 98765 43210',
      'airlineName': 'British Airways',
      'flightNumber': 'BA123',
      'airport': 'LHR',
      'arrivalDate': '2026-12-20',
      'arrivalTime': '07:45',
      'dropOffAddress': '1 Park Lane',
      'dropoffCity': 'Leeds',
      'dropoffPostcode': 'LS2 9JT',
      'passengers': 2,
      'largeBags': 3,
      'vehicleTypePreference': 'MPV',
      'maxBudget': '80',
    });
    final any = _valid().copyWith(vehicleType: 'Any', maxBudget: ' ', specialRequirements: 'x' * 400).toJson();
    expect(any.containsKey('vehicleTypePreference'), isFalse);
    expect(any.containsKey('maxBudget'), isFalse);
    expect((any['specialRequirements'] as String).length, 300);
  });

  test('airports match the backend list and the website labels', () {
    expect(kUkAirports, hasLength(26));
    expect(kUkAirports.first.label, 'Aberdeen International Airport - ABZ');
    expect(kUkAirports.map((a) => a.code).toSet(), hasLength(26));
  });

  test('airport pickup is sign-in only, like the website', () {
    expect(RouteNames.isPublicPath('/airport-pickup'), isFalse);
    expect(
      authRedirect(const AuthUnauthenticated(), Uri.parse('/airport-pickup/request')),
      '/signin?from=%2Fairport-pickup%2Frequest',
    );
  });

  group('PickupRequestCubit', () {
    late _MockRepo repo;
    setUp(() => repo = _MockRepo());

    test('prefills the name and shows errors without sending', () async {
      final cubit = PickupRequestCubit(repository: repo, name: 'Asha');
      expect(cubit.state.request.passengerName, 'Asha');
      await cubit.submit();
      expect(cubit.state.errors, isNotEmpty);
      verifyNever(() => repo.submit(any()));
      cubit.update((r) => r.copyWith(airlineName: 'BA'), 'airlineName');
      expect(cubit.state.errors.containsKey('airlineName'), isFalse);
      await cubit.close();
    });

    test('postcode lookup fills the city once the postcode is valid', () async {
      when(() => repo.cityForPostcode(any())).thenAnswer((_) async => 'Leeds');
      final cubit = PickupRequestCubit(repository: repo);
      await cubit.setPostcode('ls2');
      verifyNever(() => repo.cityForPostcode(any()));
      await cubit.setPostcode('ls2 9jt');
      expect(cubit.state.request.dropoffPostcode, 'LS2 9JT');
      expect(cubit.state.request.dropoffCity, 'Leeds');
      expect(cubit.state.lookingUpPostcode, isFalse);
      await cubit.close();
    });

    test('sends a valid form and keeps the reference', () async {
      when(() => repo.submit(any())).thenAnswer((_) async => 'AP-1A2B3C4D');
      final cubit = PickupRequestCubit(repository: repo);
      cubit.update((_) => _valid().copyWith(arrivalDate: DateTime.now().add(const Duration(days: 3))));
      await cubit.submit();
      expect(cubit.state.sent, isTrue);
      expect(cubit.state.reference, 'AP-1A2B3C4D');
      await cubit.close();
    });

    test('a failed send shows the website message', () async {
      when(() => repo.submit(any())).thenThrow(Exception('500'));
      final cubit = PickupRequestCubit(repository: repo);
      cubit.update((_) => _valid().copyWith(arrivalDate: DateTime.now()));
      await cubit.submit();
      expect(cubit.state.sent, isFalse);
      expect(cubit.state.submitError, 'Failed to submit your request. Please try again.');
      await cubit.close();
    });
  });

  testWidgets('request form renders and shows the required-field messages', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repo = _MockRepo();
    await tester.pumpWidget(signedOutApp(PickupRequestPage(cubit: PickupRequestCubit(repository: repo))));
    expect(find.text('Arrival airport *'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Submit request'), 400, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();
    expect(find.textContaining('highlighted fields'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Postcode is required'), 400, scrollable: find.byType(Scrollable).first);
    expect(find.text('Postcode is required'), findsOneWidget);
    verifyNever(() => repo.submit(any()));
  });
}
