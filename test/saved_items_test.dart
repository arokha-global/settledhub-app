import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/features/saved/data/models/saved_entry.dart';
import 'package:settledhub_app/features/saved/data/repositories/saved_repository.dart';
import 'package:settledhub_app/features/saved/presentation/cubit/saved_cubit.dart';

class _MockRepo extends Mock implements SavedRepository {}

SavedEntry _e(String id, String type, Map<String, dynamic>? listing) => SavedEntry.fromJson({
  '_id': id,
  'listingType': type,
  'listingId': 'L$id',
  'createdAt': '2026-12-01T10:00:00Z',
  'listing': listing,
  'listingUnavailable': listing == null,
  if (listing == null) 'listingUnavailableMessage': 'This listing is unavailable or has been removed',
});

void main() {
  setUpAll(() => registerFallbackValue(SavedType.job));

  group('SavedEntry', () {
    test('subtitles use the right units per type', () {
      expect(
        _e('1', 'ACCOMMODATION', {'title': 'Room', 'rentPerWeek': 180, 'city': 'Leeds'}).subtitle,
        '£180/week · Leeds',
      );
      expect(_e('2', 'MARKETPLACE', {'title': 'Desk', 'price': 2550}).subtitle, '£25.50');
      expect(_e('3', 'EVENT', {'title': 'Fair', 'price': 500, 'isFree': false}).subtitle, '£5.00');
      expect(_e('4', 'EVENT', {'title': 'Meetup', 'isFree': true}).subtitle, 'Free');
      expect(_e('5', 'CAR', {'title': 'Ford Fiesta', 'listingType': 'Rent', 'pricePerDay': 3500}).subtitle, '£35/day');
      expect(_e('6', 'CAR', {'title': 'VW Golf', 'listingType': 'Sell', 'buyPrice': 450000}).subtitle, '£4,500');
      expect(_e('7', 'JOB', {'title': 'Barista', 'companyName': 'Bean Co'}).subtitle, 'Bean Co');
    });

    test('paths open the right screen and unavailable rows have none', () {
      expect(_e('1', 'JOB', {'title': 'x'}).path, RouteNames.jobDetailPath('L1'));
      expect(_e('2', 'CAR', {'title': 'x'}).path, RouteNames.carDetailPath('L2'));
      final gone = _e('3', 'MARKETPLACE', null);
      expect(gone.unavailable, isTrue);
      expect(gone.path, isNull);
      expect(gone.title, 'Saved item');
      expect(gone.unavailableText, 'This listing is unavailable or has been removed');
    });

    test('tolerates unknown types and missing fields', () {
      final e = SavedEntry.fromJson({'listingType': 'AIRPORT_PICKUP'});
      expect(e.type, isNull);
      expect(e.path, isNull);
      expect(e.unavailable, isTrue);
    });
  });

  group('SavedCubit', () {
    late _MockRepo repo;
    setUp(() => repo = _MockRepo());

    test('groups by type in a fixed order and filters', () async {
      when(repo.all).thenAnswer(
        (_) async => [
          _e('1', 'JOB', {'title': 'a'}),
          _e('2', 'ACCOMMODATION', {'title': 'b'}),
          _e('3', 'JOB', {'title': 'c'}),
        ],
      );
      final cubit = SavedCubit(repository: repo);
      await cubit.load();
      expect(cubit.state.groups.map((g) => (g.$1, g.$2.length)), [('Accommodation', 1), ('Jobs', 2)]);
      expect(cubit.state.types, [SavedType.accommodation, SavedType.job]);
      cubit.setFilter(SavedType.job);
      expect(cubit.state.groups.single.$1, 'Jobs');
      await cubit.close();
    });

    test('remove un-saves via toggle and drops an empty filter', () async {
      when(repo.all).thenAnswer(
        (_) async => [
          _e('1', 'JOB', {'title': 'a'}),
          _e('2', 'EVENT', {'title': 'b'}),
        ],
      );
      when(() => repo.toggle(any(), any())).thenAnswer((_) async {});
      final cubit = SavedCubit(repository: repo);
      await cubit.load();
      cubit.setFilter(SavedType.event);
      expect(await cubit.remove(cubit.state.items.last), isTrue);
      verify(() => repo.toggle(SavedType.event, 'L2')).called(1);
      expect(cubit.state.items.map((e) => e.id), ['1']);
      expect(cubit.state.filter, isNull);
      await cubit.close();
    });

    test('a failed remove keeps the row', () async {
      when(repo.all).thenAnswer(
        (_) async => [
          _e('1', 'JOB', {'title': 'a'}),
        ],
      );
      when(() => repo.toggle(any(), any())).thenThrow(Exception('offline'));
      final cubit = SavedCubit(repository: repo);
      await cubit.load();
      expect(await cubit.remove(cubit.state.items.single), isFalse);
      expect(cubit.state.items, hasLength(1));
      expect(cubit.state.removing, isEmpty);
      await cubit.close();
    });

    test('ignores a stale load', () async {
      var n = 0;
      when(repo.all).thenAnswer((_) async {
        final call = ++n;
        await Future<void>.delayed(Duration(milliseconds: call == 1 ? 30 : 1));
        return [
          _e('$call', 'JOB', {'title': 't'}),
        ];
      });
      final cubit = SavedCubit(repository: repo);
      final first = cubit.load();
      await cubit.load();
      await first;
      expect(cubit.state.items.single.id, '2');
      await cubit.close();
    });
  });
}
