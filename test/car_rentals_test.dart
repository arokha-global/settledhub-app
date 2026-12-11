import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/json.dart';
import 'package:settledhub_app/features/car_rentals/data/models/car_listing.dart';
import 'package:settledhub_app/features/car_rentals/data/repositories/car_rentals_repository.dart';
import 'package:settledhub_app/features/car_rentals/presentation/cubit/car_rentals_cubit.dart';
import 'package:settledhub_app/features/car_rentals/presentation/pages/car_detail_page.dart';
import 'package:settledhub_app/features/saved/data/repositories/saved_repository.dart';

import 'helpers/signed_out.dart';

class _MockCars extends Mock implements CarRentalsRepository {}

Map<String, dynamic> _rentJson() => {
  '_id': 'c1',
  'listingType': 'RENT',
  'make': 'Toyota',
  'model': 'Yaris',
  'year': 2019,
  'colour': 'Blue',
  'transmission': 'AUTOMATIC',
  'seats': 5,
  'fuelType': 'HYBRID',
  'mileage': 42000,
  'motExpiry': '2027-03-01T00:00:00.000Z',
  'pricePerDay': 3500,
  'depositAmount': 20000,
  'photos': ['/uploads/a.jpg', 'https://cdn.example.com/b.jpg'],
  'city': 'Leeds',
  'contactPhone': '07700 900123',
  'contactEmail': 'owner@example.com',
  'isAvailable': true,
  'partnerVerified': true,
  'userId': {'_id': 'u1', 'name': 'Sam Lee', 'city': 'Leeds'},
  'createdAt': '2026-12-01T10:00:00.000Z',
};

void main() {
  setUpAll(() => registerFallbackValue(const CarFilters()));

  group('CarListing', () {
    test('parses a rental and shows pence as pounds', () {
      final c = CarListing.fromJson(_rentJson());
      expect(c.isRent, isTrue);
      expect(c.title, '2019 Toyota Yaris');
      expect(c.detailTitle, 'Toyota Yaris (2019)');
      expect(c.priceLabel, '£35/day');
      expect(c.depositLabel, '£200');
      expect(c.transmissionLabel, 'Automatic');
      expect(c.fuelLabel, 'Hybrid');
      expect(c.mileageLabel, '42,000 miles');
      expect(c.motExpiry, DateTime(2027, 3, 1));
      expect(c.photos.first, 'https://settledhub.com/uploads/a.jpg');
      expect(c.sellerLabel, 'Sam Lee');
      expect(c.sellerCity, 'Leeds');
      expect(c.locationLabel, 'Leeds');
      expect(c.hasContact, isTrue);
    });

    test('a car for sale shows its buy price', () {
      final c = CarListing.fromJson({
        '_id': 'c2',
        'listingType': 'BUY',
        'make': 'Ford',
        'model': 'Fiesta',
        'buyPrice': 450000,
      });
      expect(c.isRent, isFalse);
      expect(c.priceLabel, '£4,500');
    });

    test('tolerates missing fields like the website', () {
      final c = CarListing.fromJson({'_id': 'c3', 'year': '2015', 'seats': null, 'photos': 'x'});
      expect(c.year, 2015);
      expect(c.isRent, isFalse, reason: 'no type and no daily price');
      expect(c.priceLabel, 'Price on request');
      expect(c.photos, isEmpty);
      expect(c.isAvailable, isTrue, reason: 'schema default');
      expect(c.sellerLabel, 'Seller');
      expect(c.locationLabel, '—');
      expect(CarListing.fromJson({'_id': 'x', 'pricePerDay': 1000}).isRent, isTrue);
    });
  });

  group('CarFilters', () {
    test('defaults to rentals, newest first', () {
      final q = const CarFilters().toQuery();
      expect(q['listingType'], 'rent');
      expect(q['sort'], 'newest');
      expect(q['maxPricePerDay'], isNull);
    });

    test('rent mode sends the daily cap in pence and no buy-only filters', () {
      final q = const CarFilters(
        city: 'Leeds',
        transmission: 'MANUAL',
        fuelType: 'DIESEL',
        seats: 5,
        maxDailyPounds: 40,
        maxBuyPounds: 3000,
        yearMin: 2018,
        motValid: true,
      ).toQuery();
      expect(q['maxPricePerDay'], 4000);
      expect(q.containsKey('maxBuyPrice'), isFalse);
      expect(q.containsKey('yearMin'), isFalse);
      expect(q.containsKey('motValid'), isFalse);
      expect(q['seats'], 5);
      expect(q['transmission'], 'MANUAL');
    });

    test('sell mode sends buy filters and listingType buy', () {
      final q = const CarFilters(
        mode: CarMode.buy,
        maxDailyPounds: 40,
        maxBuyPounds: 3000,
        yearMin: 2018,
        yearMax: 2022,
        maxMileage: 60000,
        motValid: true,
      ).toQuery();
      expect(q['listingType'], 'buy');
      expect(q['maxBuyPrice'], 300000);
      expect(q['yearMin'], 2018);
      expect(q['yearMax'], 2022);
      expect(q['maxMileage'], 60000);
      expect(q['motValid'], 'true');
      expect(q.containsKey('maxPricePerDay'), isFalse);
    });

    test('both mode sends no listing type and no price caps (they would hide the other type)', () {
      final q = const CarFilters(mode: CarMode.both, maxDailyPounds: 40, maxBuyPounds: 3000).toQuery();
      expect(q['listingType'], isNull);
      expect(q.containsKey('maxPricePerDay'), isFalse);
      expect(q.containsKey('maxBuyPrice'), isFalse);
      expect(const CarFilters(mode: CarMode.both, maxDailyPounds: 40).activeCount, 0);
    });

    test('clear keeps mode and search', () {
      final f = const CarFilters(mode: CarMode.buy, search: 'golf', city: 'York', maxBuyPounds: 900).cleared();
      expect(f.mode, CarMode.buy);
      expect(f.search, 'golf');
      expect(f.city, isNull);
      expect(f.isEmpty, isFalse);
      expect(CarMode.buy.label, 'Sell');
    });
  });

  test('car routes are public and cars are saveable', () {
    expect(RouteNames.isPublicPath('/car-rentals'), isTrue);
    expect(RouteNames.isPublicPath('/car-rentals/c1'), isTrue);
    expect(RouteNames.carDetailPath('c1'), '/car-rentals/c1');
    expect(SavedType.car.api, 'CAR');
  });

  test('CarRentalsCubit: switching mode drops a slower earlier response', () async {
    final repo = _MockCars();
    final slow = Completer<Paged<CarListing>>();
    when(() => repo.list(filters: const CarFilters(), page: 1)).thenAnswer((_) => slow.future);
    when(() => repo.list(filters: const CarFilters(mode: CarMode.buy), page: 1)).thenAnswer(
      (_) async => Paged(
        items: [
          CarListing.fromJson({'_id': 'sale'}),
        ],
        total: 1,
        page: 1,
        limit: 20,
      ),
    );
    final cubit = CarRentalsCubit(repo);
    final first = cubit.load();
    cubit.setMode(CarMode.buy);
    await Future<void>.delayed(Duration.zero);
    slow.complete(
      Paged(
        items: [
          CarListing.fromJson({'_id': 'rent'}),
        ],
        total: 1,
        page: 1,
        limit: 20,
      ),
    );
    await first;
    expect(cubit.state.items.single.id, 'sale');
    expect(cubit.state.filters.mode, CarMode.buy);
    await cubit.close();
  });

  testWidgets('car page shows price, details and seller contact', (tester) async {
    final repo = _MockCars();
    when(() => repo.byId('c1')).thenAnswer((_) async => CarListing.fromJson(_rentJson()));
    await tester.pumpWidget(signedOutApp(CarDetailPage(id: 'c1', repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('£35/day'), findsOneWidget);
    expect(find.text('Toyota Yaris (2019)'), findsOneWidget);
    expect(find.text('Vehicle Certified'), findsOneWidget);
    expect(find.text('Call 07700 900123'), findsOneWidget);
    expect(find.text('Email owner@example.com'), findsOneWidget);
  });
}
