import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/features/dashboard/data/models/dashboard_models.dart';
import 'package:settledhub_app/features/post_listing/data/models/listing_drafts.dart';
import 'package:settledhub_app/features/post_listing/data/models/marketplace_subcategories.dart';
import 'package:settledhub_app/features/post_listing/data/repositories/post_listing_repository.dart';
import 'package:settledhub_app/features/post_listing/presentation/cubit/listing_form_cubits.dart';
import 'package:settledhub_app/features/post_listing/presentation/pages/marketplace_form_page.dart';
import 'package:settledhub_app/features/post_listing/presentation/widgets/post_listing_sheet.dart';

import 'helpers/signed_out.dart';

class _MockRepo extends Mock implements PostListingRepository {}

AccommodationDraft _complete() => AccommodationDraft(
  posterType: 'landlord',
  intent: 'single_room',
  contactEmail: 'owner@example.com',
  contactPhone: '+44 7700 900000',
  title: ' Room near Uni ',
  propertyType: 'shared_house',
  bedrooms: '3',
  bathrooms: '1',
  furnished: 'furnished',
  street: '26 Hagley Rd W',
  city: 'Birmingham',
  postcode: 'b67 5ey',
  description: 'Bright room',
  monthlyRent: '866',
  deposit: '500',
  availableFrom: DateTime.utc(2027, 1, 15),
  minLease: '6',
  billsIncluded: const ['Internet'],
  amenities: const ['WiFi'],
  photos: const [
    DraftPhoto.uploaded('https://cdn/1.jpg'),
    DraftPhoto.local(name: 'b.png', path: '/tmp/b.png'),
  ],
);

void main() {
  setUpAll(() {
    registerFallbackValue(const DraftPhoto.uploaded(''));
    registerFallbackValue(<String, dynamic>{});
  });

  group('accommodation draft', () {
    test('each step blocks on the website required fields', () {
      const d = AccommodationDraft();
      expect(d.stepErrors(0).keys, ['contactEmail', 'contactPhone']);
      expect(d.stepErrors(1).keys, {'title', 'propertyType', 'bedrooms', 'bathrooms', 'furnished', 'description'});
      expect(d.stepErrors(2).keys, {'street', 'city', 'postcode'});
      expect(d.stepErrors(3).keys, {'monthlyRent', 'deposit', 'availableFrom', 'minLease'});
      expect(d.stepErrors(4), {'photos': 'Add at least one photo'});
      expect(d.stepErrors(5), isEmpty);
      for (var s = 0; s < 6; s++) {
        expect(_complete().stepErrors(s), isEmpty, reason: 'step $s');
      }
      expect(_complete().copyWith(postcode: '12345').stepErrors(2), {'postcode': 'Invalid Pin'});
    });

    test('payload matches the website: weekly rent from monthly, upper-case postcode, review status', () {
      final j = _complete().toJson(imageUrls: const ['u1', 'u2']);
      expect(j['rentPerWeek'], 200.0);
      expect(j['deposit'], 500);
      expect(j['title'], 'Room near Uni');
      expect(j['bedrooms'], 3);
      expect(j['availableFrom'], '2027-01-15T00:00:00.000Z');
      expect(j['address'], {'street': '26 Hagley Rd W', 'city': 'Birmingham', 'postcode': 'B67 5EY'});
      expect(j['imageUrls'], ['u1', 'u2']);
      expect(j['approvalStatus'], 'PENDING_REVIEW');
      expect(j.containsKey('floor'), isFalse);
      expect(_complete().toJson(imageUrls: const [], forCreate: false).containsKey('approvalStatus'), isFalse);
    });

    test('edit prefill converts weekly rent back to monthly', () {
      final d = AccommodationDraft.fromJson({
        'title': 'Flat',
        'rentPerWeek': 200,
        'deposit': 500,
        'bedrooms': 2,
        'address': {'postcode': 'LS2 9JT', 'city': 'Leeds'},
        'imageUrls': ['a', 'b'],
      });
      expect(d.monthlyRent, '866');
      expect(d.deposit, '500');
      expect(d.bedrooms, '2');
      expect(d.postcode, 'LS2 9JT');
      expect(d.photos.every((p) => p.isUploaded), isTrue);
    });
  });

  group('marketplace draft', () {
    test('price is sent in pence and edit prefill shows pounds', () {
      const d = MarketplaceDraft(title: 'Desk', price: '12.5', category: 'furniture');
      expect(d.errors(), isEmpty);
      final j = d.toJson(photoUrls: const ['p']);
      expect(j['price'], 1250);
      expect(j['photos'], ['p']);
      expect(j['approvalStatus'], 'PENDING_REVIEW');
      expect(MarketplaceDraft.fromJson({'price': 1250}).price, '12.5');
      expect(MarketplaceDraft.fromJson({'price': 4000}).price, '40');
    });

    test('required fields and link check', () {
      expect(const MarketplaceDraft().errors().keys, {'title', 'category', 'price'});
      expect(const MarketplaceDraft(title: 'x', category: 'other', price: '0', linkUrl: 'gumtree.com').errors(), {
        'linkUrl': 'Enter a full link starting with https://',
      });
    });

    test('subcategories copied from the website', () {
      expect(kMarketplaceSubcategories.length, 13);
      expect(kMarketplaceSubcategories['furniture']!.first, ('sofas-chairs', 'Sofas & Chairs'));
    });
  });

  test('edit routes only for modules the app can edit', () {
    MyListing l(String type) => MyListing.fromJson({'id': 'x1', 'title': 't', 'listingType': type});
    expect(editPathFor(l('accommodation')), '/dashboard/accommodation/x1/edit');
    expect(editPathFor(l('marketplace')), '/dashboard/marketplace/x1/edit');
    expect(editPathFor(l('jobs')), isNull);
  });

  group('accommodation cubit', () {
    test('postcode lookup fills the address and ignores stale answers', () async {
      final repo = _MockRepo();
      final slow = Completer<PostcodePlace?>();
      when(() => repo.lookupPostcode('B67 5E')).thenAnswer((_) => slow.future);
      when(
        () => repo.lookupPostcode('B67 5EY'),
      ).thenAnswer((_) async => (city: 'Sandwell', district: 'Abbey', region: 'West Midlands'));
      final c = AccommodationFormCubit(repository: repo);
      unawaited(c.setPostcode('b67 5e'));
      await c.setPostcode('b67 5ey');
      slow.complete((city: 'Wrong', district: null, region: null));
      await Future<void>.delayed(Duration.zero);
      expect(c.state.draft.postcode, 'B67 5EY');
      expect(c.state.draft.city, 'Sandwell');
      expect(c.state.draft.region, 'West Midlands');
      expect(c.state.postcodeError, isNull);

      when(() => repo.lookupPostcode('ZZ1 1ZZ')).thenAnswer((_) async => null);
      await c.setPostcode('ZZ1 1ZZ');
      expect(c.state.postcodeError, 'Invalid Pin');
      when(() => repo.lookupPostcode('M1 1AE')).thenThrow(Exception('offline'));
      await c.setPostcode('M1 1AE');
      expect(c.state.postcodeError, 'Error looking up postcode');
      await c.close();
    });

    test('next() stops on errors; submit uploads new photos then creates', () async {
      final repo = _MockRepo();
      when(() => repo.upload(any())).thenAnswer((i) async {
        final p = i.positionalArguments.first as DraftPhoto;
        return p.url ?? 'https://cdn/new.png';
      });
      when(() => repo.saveAccommodation(any(), id: any(named: 'id'))).thenAnswer((_) async {});
      final c = AccommodationFormCubit(repository: repo);
      expect(c.next(), isFalse);
      expect(c.state.errors.keys, contains('contactEmail'));

      c.update((_) => _complete());
      await c.submit();
      expect(c.state.status.done, isTrue);
      final body = verify(() => repo.saveAccommodation(captureAny(), id: null)).captured.single as Map;
      expect(body['imageUrls'], ['https://cdn/1.jpg', 'https://cdn/new.png']);
      expect(body['approvalStatus'], 'PENDING_REVIEW');
      await c.close();
    });

    test('a failed upload shows the API message and does not save', () async {
      final repo = _MockRepo();
      when(() => repo.upload(any())).thenThrow(ApiException('File size must be under 5MB'));
      final c = AccommodationFormCubit(repository: repo)..update((_) => _complete());
      await c.submit();
      expect(c.state.status.submitError, 'File size must be under 5MB');
      verifyNever(() => repo.saveAccommodation(any(), id: any(named: 'id')));
      await c.close();
    });

    test('editing loads the listing and saves without changing its status', () async {
      final repo = _MockRepo();
      when(() => repo.loadAccommodation('a1')).thenAnswer((_) async => _complete());
      when(() => repo.upload(any())).thenAnswer((_) async => 'u');
      when(() => repo.saveAccommodation(any(), id: any(named: 'id'))).thenAnswer((_) async {});
      final c = AccommodationFormCubit(repository: repo, editId: 'a1');
      await c.loadForEdit();
      expect(c.state.draft.title, ' Room near Uni ');
      await c.submit();
      final body = verify(() => repo.saveAccommodation(captureAny(), id: 'a1')).captured.single as Map;
      expect(body.containsKey('approvalStatus'), isFalse);
      await c.close();
    });
  });

  testWidgets('marketplace form blocks an empty submit, then posts', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repo = _MockRepo();
    when(() => repo.saveMarketplace(any(), id: any(named: 'id'))).thenAnswer((_) async {});
    await tester.pumpWidget(signedOutApp(MarketplaceFormPage(cubit: MarketplaceFormCubit(repository: repo))));
    expect(find.text('Item Details'), findsOneWidget);

    await tester.tap(find.text('Submit Listing'));
    await tester.pump();
    expect(find.text('Item title is required'), findsWidgets);
    verifyNever(() => repo.saveMarketplace(any(), id: any(named: 'id')));

    await tester.enterText(find.widgetWithText(TextField, 'Item Title'), 'Desk lamp');
    await tester.enterText(find.widgetWithText(TextField, 'Price (£)'), '7');
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Furniture').last);
    await tester.pumpAndSettle();
    expect(find.text('Select subcategory (optional)'), findsOneWidget);
    await tester.tap(find.text('Submit Listing'));
    await tester.pump();
    final body = verify(() => repo.saveMarketplace(captureAny(), id: null)).captured.single as Map;
    expect(body['price'], 700);
    expect(body['category'], 'furniture');
  });
}
