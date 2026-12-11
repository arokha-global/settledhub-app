import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/features/dashboard/data/models/dashboard_models.dart';
import 'package:settledhub_app/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:settledhub_app/features/my_listings/presentation/cubit/my_listings_cubit.dart';

class _MockRepo extends Mock implements DashboardRepository {}

MyListing _l(String id, String type, String status, {String title = 'Listing'}) =>
    MyListing.fromJson({'id': id, 'listingType': type, 'status': status, 'title': '$title $id'});

void main() {
  setUpAll(() => registerFallbackValue(_l('x', 'accommodation', 'ACTIVE')));

  group('MyListing', () {
    test('reads the lowercase module names the API sends', () {
      expect(_l('1', 'accommodation', 'ACTIVE').module, ListingModule.accommodation);
      expect(_l('2', 'cars', 'ACTIVE').module, ListingModule.cars);
      expect(_l('3', 'ACCOMMODATION', 'ACTIVE').module, ListingModule.accommodation);
      expect(MyListing.fromJson({}).module, isNull);
    });

    test('status groups: pending covers PENDING and PENDING_REVIEW', () {
      expect(_l('1', 'events', 'PENDING').isPending, isTrue);
      expect(_l('2', 'marketplace', 'PENDING_REVIEW').isPending, isTrue);
      expect(_l('3', 'events', 'EXPIRED').statusGroup, ListingStatusGroup.archived);
      expect(_l('4', 'advisers', 'APPROVED').isLive, isTrue);
    });

    test('only live listings open in the app', () {
      expect(_l('1', 'accommodation', 'ACTIVE').publicPath, RouteNames.accommodationDetailPath('1'));
      expect(_l('2', 'jobs', 'ACTIVE').publicPath, RouteNames.jobDetailPath('2'));
      expect(_l('3', 'marketplace', 'PENDING_REVIEW').publicPath, isNull);
      expect(_l('3', 'marketplace', 'PENDING_REVIEW').websiteViewUri?.query, 'type=marketplace');
    });

    test('actions follow what the API supports', () {
      final room = _l('1', 'accommodation', 'ACTIVE');
      expect((room.canMarkSold, room.canDeactivate, room.canDelete), (true, true, true));
      final sold = _l('2', 'accommodation', 'SOLD');
      expect(sold.canMarkSold, isFalse);
      expect(_l('3', 'accommodation', 'ARCHIVED').canDeactivate, isFalse);
      expect(_l('4', 'events', 'ACTIVE').canDelete, isTrue);
      final item = _l('5', 'marketplace', 'ACTIVE');
      expect((item.canMarkSold, item.canDeactivate, item.canDelete), (false, false, false));
      expect(_l('6', 'jobs', 'ACTIVE').websiteEditUri, isNull, reason: 'jobs are edited by admins only');
    });
  });

  group('MyListingsCubit', () {
    late _MockRepo repo;
    setUp(() {
      repo = _MockRepo();
      when(repo.myListings).thenAnswer(
        (_) async => [
          _l('1', 'accommodation', 'ACTIVE', title: 'Room'),
          _l('2', 'events', 'PENDING', title: 'Party'),
          _l('3', 'marketplace', 'PENDING_REVIEW', title: 'Desk'),
        ],
      );
    });

    test('filters by module, status and search on the device', () async {
      final cubit = MyListingsCubit(repository: repo);
      await cubit.load();
      cubit.setStatus(ListingStatusGroup.pending);
      expect(cubit.state.visible.map((l) => l.id), ['2', '3']);
      cubit.setModule(ListingModule.events);
      expect(cubit.state.visible.map((l) => l.id), ['2']);
      cubit
        ..setModule(null)
        ..setStatus(null)
        ..search('desk');
      expect(cubit.state.visible.map((l) => l.id), ['3']);
      expect(cubit.state.countFor(ListingModule.accommodation), 1);
      await cubit.close();
    });

    test('mark sold patches the status and updates the row', () async {
      when(() => repo.setAccommodationStatus(any(), any())).thenAnswer((_) async {});
      final cubit = MyListingsCubit(repository: repo);
      await cubit.load();
      expect(await cubit.markSold(cubit.state.all.first), isNull);
      verify(() => repo.setAccommodationStatus('1', 'SOLD')).called(1);
      expect(cubit.state.all.first.statusGroup, ListingStatusGroup.sold);
      await cubit.close();
    });

    test('delete removes the row; failures keep it and return the message', () async {
      when(() => repo.deleteListing(any())).thenAnswer((_) async {});
      final cubit = MyListingsCubit(repository: repo);
      await cubit.load();
      expect(await cubit.delete(cubit.state.all[1]), isNull);
      expect(cubit.state.all.map((l) => l.id), ['1', '3']);
      when(() => repo.deleteListing(any())).thenThrow(ApiException('Accommodation not found'));
      expect(await cubit.delete(cubit.state.all.first), 'Accommodation not found');
      expect(cubit.state.all, hasLength(2));
      expect(cubit.state.busy, isEmpty);
      await cubit.close();
    });
  });

  group('resubmit', () {
    late _MockRepo repo;
    final rejected = _l('9', 'marketplace', 'REJECTED').copyWith(rejectionReason: 'Blurry photos', canResubmit: true);
    setUp(() {
      repo = _MockRepo();
      when(repo.myListings).thenAnswer((_) async => [rejected]);
    });

    test('labels follow the website', () {
      expect(_l('1', 'events', 'DRAFT').resubmitLabel, 'Send for review');
      expect(_l('1', 'events', 'EXPIRED').resubmitLabel, 'Renew');
      expect(rejected.resubmitLabel, 'Resubmit');
    });

    test('sent for review clears the reason', () async {
      when(() => repo.resubmit(any())).thenAnswer((_) async => 'pending_review');
      final c = MyListingsCubit(repository: repo);
      await c.load();
      expect(await c.resubmit(rejected), "Sent for review. We'll let you know when it's approved.");
      final l = c.state.all.single;
      expect(l.isPending, isTrue);
      expect(l.rejectionReason, isNull);
      expect(l.canResubmit, isFalse);
    });

    test('auto-approved modules go live', () async {
      when(() => repo.resubmit(any())).thenAnswer((_) async => 'live');
      final c = MyListingsCubit(repository: repo);
      await c.load();
      expect(await c.resubmit(rejected), 'Your listing is live again.');
      expect(c.state.all.single.isLive, isTrue);
    });

    test('a conflict refreshes the list', () async {
      when(() => repo.resubmit(any())).thenThrow(ApiException('Only draft…', statusCode: 409));
      final c = MyListingsCubit(repository: repo);
      await c.load();
      expect(await c.resubmit(rejected), "This listing can't be resubmitted right now. We've refreshed its status.");
      await Future<void>.delayed(Duration.zero);
      verify(repo.myListings).called(2);
    });
  });
}
