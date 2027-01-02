import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/core/network/json.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/accommodation/data/models/accommodation_model.dart';
import 'package:settledhub_app/features/accommodation/data/models/partner_home.dart';
import 'package:settledhub_app/features/accommodation/data/repositories/accommodation_repository.dart';
import 'package:settledhub_app/features/accommodation/presentation/cubit/accommodation_list_cubit.dart';
import 'package:settledhub_app/features/accommodation/presentation/pages/partner_home_page.dart';
import 'package:settledhub_app/features/accommodation/presentation/widgets/accommodation_card.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';

class _MockApi extends Mock implements ApiClient {}

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockRepo extends Mock implements AccommodationRepository {}

Map<String, dynamic> homeJson({int id = 2051, String name = 'Scape Shoreditch', Map<String, dynamic>? more}) => {
  'id': id,
  'name': name,
  'locationName': 'London N1 6AD, UK',
  'thumbnail': 'https://img.example/a.jpg',
  'images': ['https://img.example/a.jpg', 'https://img.example/b.jpg'],
  'priceFrom': 325,
  'priceTo': 480,
  'currency': 'pound',
  'duration': 'weekly',
  'deposit': 250,
  'roomTypeCount': 1,
  'bedrooms': {'min': 1, 'max': 3},
  'bathrooms': {'min': 1, 'max': 1},
  'amenities': ['Gym'],
  'billsIncluded': ['Internet'],
  'searchText': 'scape shoreditch gym',
  'rooms': [
    {
      'id': 9,
      'name': 'Studio',
      'priceFrom': 325,
      'currency': 'pound',
      'duration': 'weekly',
      'availableFrom': '12 Feb, 2027',
      'available': true,
    },
  ],
  ...?more,
};

PartnerHome home(int id, {String location = 'london', int page = 1, Map<String, dynamic>? more}) =>
    PartnerHome.fromJson(homeJson(id: id, more: more), location: location, page: page);

Paged<Accommodation> own(List<String> ids, {int? total}) => Paged(
  items: [for (final id in ids) Accommodation(id: id, title: id)],
  total: total ?? ids.length,
  page: 1,
  limit: ids.isEmpty ? 20 : ids.length,
);

void main() {
  setUpAll(() => registerFallbackValue(const AccommodationFilters()));

  group('PartnerHome', () {
    test('reads prices, ranges, photos and rooms', () {
      final h = home(1);
      expect(h.priceLabel, 'From £325/week');
      expect(h.depositLabel, '£250');
      expect((h.bedrooms, h.bathrooms), ('1–3', '1'));
      expect(h.imageUrls, ['https://img.example/a.jpg', 'https://img.example/b.jpg']);
      expect(h.rooms.single.priceLabel, '£325/week');
    });

    test('survives missing fields', () {
      final h = PartnerHome.fromJson(const {'id': 5});
      expect(h.priceLabel, 'Price on request');
      expect(h.coverImage, isNull);
      expect(h.matches(const AccommodationFilters(maxRent: 100, bedrooms: 2)), isTrue);
    });

    test('compares monthly prices as weekly rent', () {
      final h = home(1, more: {'duration': 'monthly', 'priceFrom': 1300, 'priceTo': 1300});
      expect(h.priceLabel, '£1,300/month');
      expect(h.weeklyPrice, closeTo(300, 0.01));
      expect(h.matches(const AccommodationFilters(maxRent: 310)), isTrue);
      expect(h.matches(const AccommodationFilters(maxRent: 290)), isFalse);
    });

    test('filters by text, rent and bedrooms', () {
      final h = home(1);
      expect(h.matches(const AccommodationFilters(search: 'Shoreditch')), isTrue);
      expect(h.matches(const AccommodationFilters(search: 'london')), isTrue);
      expect(h.matches(const AccommodationFilters(search: 'Vita')), isFalse);
      expect(h.matches(const AccommodationFilters(minRent: 400)), isFalse);
      expect(h.matches(const AccommodationFilters(bedrooms: 3)), isTrue);
      expect(h.matches(const AccommodationFilters(bedrooms: 4)), isFalse);
    });
  });

  test('chooses the place to ask the partner feed for', () {
    expect(partnerLocationFor(const AccommodationFilters()), 'london');
    expect(partnerLocationFor(const AccommodationFilters(search: 'Flats in Leeds')), 'leeds');
    expect(partnerLocationFor(const AccommodationFilters(search: 'leeds', city: 'York')), 'york');
    expect(partnerLocationFor(const AccommodationFilters(search: 'Bathroom')), 'london');
  });

  test('requests and enquiries use the website fields', () async {
    final api = _MockApi();
    final repo = AccommodationRepository(api);
    when(() => api.get(any(), query: any(named: 'query'))).thenAnswer((_) async => {'data': [homeJson()]});
    when(() => api.post(any(), data: any(named: 'data'))).thenAnswer((_) async => {});

    final result = await repo.partnerHomes('leeds', page: 2);
    expect((result.items.single.browseLocation, result.items.single.browsePage, result.hasMore), ('leeds', 2, false));
    verify(() => api.get('/v1/amber/inventories', query: {'location': 'leeds', 'limit': 50, 'page': 2})).called(1);

    await repo.enquirePartner(
      result.items.single,
      EnquiryRequest(fullName: ' Priya ', email: 'p@example.com', phone: '+447000000000', moveInDate: DateTime(2027, 9, 1)),
      room: result.items.single.rooms.single,
    );
    final data = verify(() => api.post('/v1/amber/leads', data: captureAny(named: 'data'))).captured.single;
    expect(data, {
      'inventoryId': 2051,
      'propertyName': 'Scape Shoreditch',
      'locationPlaceName': 'leeds',
      'roomTypeId': 9,
      'roomTypeName': 'Studio',
      'name': 'Priya',
      'email': 'p@example.com',
      'phone': '+447000000000',
      'preferences': {'moveInDate': '2027-09-01'},
    });
  });

  group('AccommodationListCubit', () {
    late _MockRepo repo;
    setUp(() => repo = _MockRepo());

    void stubOwn(Future<Paged<Accommodation>> Function() answer) => when(
      () => repo.list(filters: any(named: 'filters'), page: any(named: 'page')),
    ).thenAnswer((_) => answer());

    void stubPartners(Future<({List<PartnerHome> items, bool hasMore})> Function(int page) answer) => when(
      () => repo.partnerHomes(any(), page: any(named: 'page')),
    ).thenAnswer((i) => answer(i.namedArguments[#page] as int));

    test('shows SettledHub listings, then partner homes, up to three pages', () async {
      stubOwn(() async => own(['a', 'b']));
      stubPartners((page) async => (items: [home(page), home(100)], hasMore: true));
      final cubit = AccommodationListCubit(repo);
      await cubit.load();
      expect(cubit.state.items.length, 2);
      expect(cubit.state.visiblePartners.map((h) => h.id), [1, 100]);
      await cubit.loadMore();
      await cubit.loadMore();
      await cubit.loadMore();
      expect(cubit.state.partners.map((h) => h.id), [1, 100, 2, 3]);
      expect(cubit.state.showsTail, isFalse);
      verify(() => repo.partnerHomes('london', page: any(named: 'page'))).called(3);
    });

    test('holds partner homes back until every own listing is loaded', () async {
      stubOwn(() async => own(['a'], total: 2));
      stubPartners((_) async => (items: [home(1)], hasMore: false));
      final cubit = AccommodationListCubit(repo);
      await cubit.load();
      expect(cubit.state.visiblePartners, isEmpty);
      expect(cubit.state.showsTail, isTrue);
    });

    test('a partner failure keeps own listings and can be retried', () async {
      var fail = true;
      stubOwn(() async => own(['a']));
      stubPartners((page) async => fail ? throw ApiException('down') : (items: [home(page)], hasMore: false));
      final cubit = AccommodationListCubit(repo);
      await cubit.load();
      expect((cubit.state.items.length, cubit.state.partnersFailed, cubit.state.error), (1, true, null));
      fail = false;
      await cubit.retryPartners();
      expect((cubit.state.partners.single.id, cubit.state.partnersFailed), (1, false));
    });

    test('partner homes still show when own listings fail', () async {
      stubOwn(() async => throw ApiException('down'));
      stubPartners((_) async => (items: [home(1)], hasMore: false));
      final cubit = AccommodationListCubit(repo);
      await cubit.load();
      expect(cubit.state.visiblePartners.length, 1);
      expect(cubit.state.isEmpty, isFalse);
    });

    test('ignores partner homes from an older search', () async {
      stubOwn(() async => own([]));
      final slow = Completer<({List<PartnerHome> items, bool hasMore})>();
      when(() => repo.partnerHomes('london', page: 1)).thenAnswer((_) => slow.future);
      when(() => repo.partnerHomes('leeds', page: 1)).thenAnswer(
        (_) async => (items: [home(7, location: 'leeds', more: {'locationName': 'Leeds LS2'})], hasMore: false),
      );
      final cubit = AccommodationListCubit(repo);
      final first = cubit.load();
      await cubit.load(filters: const AccommodationFilters(search: 'Leeds'));
      slow.complete((items: [home(1)], hasMore: false));
      await first;
      expect(cubit.state.partners.map((h) => h.id), [7]);
    });
  });

  testWidgets('partner page lists rooms and asks signed-out users to sign in', (tester) async {
    final auth = _MockAuth();
    whenListen(auth, const Stream<AuthState>.empty(), initialState: const AuthUnauthenticated());
    final repo = _MockRepo();
    when(() => repo.partnerHome(2051, location: 'london')).thenAnswer((_) async => home(2051));
    await tester.pumpWidget(BlocProvider<AuthBloc>.value(
      value: auth,
      child: MaterialApp(
        theme: AppTheme.light,
        home: PartnerHomePage(id: 2051, location: 'london', repository: repo),
      ),
    ));
    await tester.pump();
    await tester.pump();
    expect(find.text('Scape Shoreditch'), findsOneWidget);
    expect(find.text('Sign in to enquire'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Studio'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('From 12 Feb, 2027'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('partner card shows its details and stays usable at large text', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: const MediaQueryData(size: Size(360, 800), textScaler: TextScaler.linear(2)),
        child: Scaffold(
          body: SingleChildScrollView(child: PartnerHomeCard(home: home(1), onTap: () => tapped = true)),
        ),
      ),
    ));
    for (final text in ['Partner', '1 room option', 'Bills included', 'Scape Shoreditch', 'From £325/week']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Scape Shoreditch'));
    await tester.tap(find.text('Scape Shoreditch'));
    expect(tapped, isTrue);
  });
}
