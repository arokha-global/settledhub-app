import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/api_endpoints.dart';
import 'package:settledhub_app/core/network/json.dart';
import 'package:settledhub_app/features/local_stores/data/models/local_store.dart';
import 'package:settledhub_app/features/local_stores/data/repositories/local_stores_repository.dart';
import 'package:settledhub_app/features/local_stores/presentation/cubit/local_stores_cubit.dart';
import 'package:settledhub_app/features/local_stores/presentation/pages/local_store_detail_page.dart';
import 'package:settledhub_app/features/local_stores/presentation/pages/store_claim_page.dart';

import 'helpers/signed_out.dart';

class _MockStores extends Mock implements LocalStoresRepository {}

LocalStore _store(String id) => LocalStore(id: id, slug: 'slug-$id', name: 'Store $id');

Map<String, dynamic> _json() => {
  '_id': 's1',
  'slug': 'spice-bazaar',
  'name': 'Spice Bazaar',
  'category': 'Indian Grocery',
  'description': 'Fresh produce',
  'coverImage': 'https://cdn.example.com/cover.jpg',
  'address': {'street': '12 High St', 'city': 'Leeds', 'postcode': 'LS1 1AA'},
  'contact': {'phone': '0113 000 0000', 'email': 'hi@spice.example', 'website': 'spice.example'},
  'promotions': [
    {
      'title': 'Welcome',
      'discount': '10%',
      'code': 'welcome10',
      'expiry': '2026-12-31T00:00:00.000Z',
      'terms': 'One per student',
    },
    {'title': 'Old', 'discount': '5%', 'code': 'OLD5', 'expiry': '2026-01-01T00:00:00.000Z'},
  ],
  'acceptsStudentDiscount': true,
  'approvalStatus': 'APPROVED',
};

void main() {
  setUpAll(() => registerFallbackValue(const StoreFilters()));

  group('LocalStore', () {
    test('parses the schema shape', () {
      final s = LocalStore.fromJson(_json());
      expect(s.id, 's1');
      expect(s.slug, 'spice-bazaar');
      expect(s.address, '12 High St, Leeds, LS1 1AA');
      expect(s.websiteUri.toString(), 'https://spice.example');
      expect(s.websiteLabel, 'spice.example');
      expect(s.promotions.first.code, 'WELCOME10', reason: 'schema uppercases codes');
      expect(s.promotions.first.expiry, DateTime(2026, 12, 31));
      expect(s.promotions.first.terms, 'One per student');
      expect(s.acceptsStudentDiscount, isTrue);
      expect(s.directionsUri!.queryParameters['query'], 'Spice Bazaar, 12 High St, Leeds, LS1 1AA');
    });

    test('tolerates a bare list row', () {
      final s = LocalStore.fromJson({'_id': 's2', 'slug': 'x', 'promotions': 'oops', 'address': null});
      expect(s.name, 'Untitled Store');
      expect(s.categoryLabel, 'Local Store');
      expect(s.address, '');
      expect(s.directionsUri, isNull);
      expect(s.promotions, isEmpty);
      expect(s.hasContact, isFalse);
    });

    test('directions fall back to name and city', () {
      final s = LocalStore.fromJson({
        '_id': 'a',
        'slug': 'a',
        'name': 'Barber',
        'address': {'city': 'York'},
      });
      expect(s.directionsUri!.queryParameters['query'], 'Barber, York');
    });

    test('promotion expiry is by calendar day', () {
      final p = StorePromotion.fromJson({'title': 't', 'discount': 'd', 'code': 'c', 'expiry': '2026-12-11T00:00:00Z'});
      expect(p.isExpired(DateTime(2026, 12, 11, 23)), isFalse);
      expect(p.isExpired(DateTime(2026, 12, 12)), isTrue);
      expect(const StorePromotion(title: 't', discount: 'd', code: 'c').isExpired(), isFalse);
    });
  });

  test('filters build the API query', () {
    expect(const StoreFilters().toQuery(), {'search': null, 'category': null, 'city': null});
    final f = const StoreFilters(search: 'sim', category: 'Electronics & SIM').withCity('Leeds');
    expect(f.toQuery(), {'search': 'sim', 'category': 'Electronics & SIM', 'city': 'Leeds'});
    expect(f.activeCount, 1);
    expect(f.copyWith(clearCategory: true).category, isNull);
    expect(f.copyWith(clearCategory: true).city, 'Leeds');
  });

  test('routes, endpoints and claim URL', () {
    expect(RouteNames.isPublicPath('/local-stores'), isTrue);
    expect(RouteNames.isPublicPath('/local-stores/spice/claim/A1'), isTrue);
    expect(RouteNames.storeClaimPath('spice', 'A B'), '/local-stores/spice/claim/A%20B');
    expect(ApiEndpoints.localStoreBySlug('a b'), '/v1/local-stores/a%20b');
    expect(StoreClaimPage.claimUrl('spice', 'WELCOME10'), 'https://settledhub.com/claim/spice/WELCOME10');
  });

  group('LocalStoresCubit', () {
    late _MockStores repo;
    setUp(() => repo = _MockStores());

    test('city filter reloads from page 1 and ignores stale responses', () async {
      final slow = Completer<Paged<LocalStore>>();
      when(() => repo.list(filters: const StoreFilters(), page: 1)).thenAnswer((_) => slow.future);
      when(
        () => repo.list(filters: const StoreFilters(city: 'Leeds'), page: 1),
      ).thenAnswer((_) async => Paged(items: [_store('leeds')], total: 1, page: 1, limit: 20));
      final cubit = LocalStoresCubit(repo);
      final first = cubit.load();
      await Future<void>.delayed(Duration.zero);
      cubit.setCity('Leeds');
      await Future<void>.delayed(Duration.zero);
      slow.complete(Paged(items: [_store('all')], total: 1, page: 1, limit: 20));
      await first;
      expect(cubit.state.items.single.id, 'leeds');
      expect(cubit.state.hasMore, isFalse);
      await cubit.close();
    });
  });

  testWidgets('store page shows contact, directions and promotions; expired offers cannot be claimed', (tester) async {
    final repo = _MockStores();
    when(() => repo.bySlug('spice-bazaar')).thenAnswer((_) async => LocalStore.fromJson(_json()));
    await tester.pumpWidget(signedOutApp(LocalStoreDetailPage(slug: 'spice-bazaar', repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('Spice Bazaar'), findsOneWidget);
    expect(find.text('Get directions'), findsOneWidget);
    expect(find.text('Call 0113 000 0000'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('OLD5'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('WELCOME10'), findsOneWidget);
    expect(find.text('Claim Now'), findsOneWidget, reason: 'only the live offer');
    expect(find.textContaining('Expired'), findsOneWidget);
  });
}
