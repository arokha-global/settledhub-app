import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/json.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/events/data/models/event_model.dart';
import 'package:settledhub_app/features/events/data/repositories/events_repository.dart';
import 'package:settledhub_app/features/events/presentation/cubit/events_list_cubit.dart';
import 'package:settledhub_app/features/events/presentation/pages/events_list_page.dart';
import 'package:settledhub_app/features/saved/data/repositories/saved_repository.dart';

class _MockEvents extends Mock implements EventsRepository {}

EventItem _event(String id) => EventItem(id: id, title: 'Event $id');

Paged<EventItem> _page(List<String> ids, {int total = 2, int page = 1, int limit = 20}) =>
    Paged(items: ids.map(_event).toList(), total: total, page: page, limit: limit);

void main() {
  setUpAll(() => registerFallbackValue(const EventFilters()));

  group('EventItem', () {
    test('parses a detail payload', () {
      final e = EventItem.fromJson({
        '_id': 'e1',
        'title': 'Diwali Night',
        'category': 'CULTURAL',
        'description': 'Lights and food',
        'bannerImage': '/uploads/diwali.jpg',
        'date': '2026-12-12T00:00:00.000Z',
        'time': '7:00 PM',
        'duration': '3 hours',
        'ageLimit': 18,
        'venue': 'Town Hall',
        'city': 'Leeds',
        'isOnline': false,
        'capacity': 200,
        'isFree': false,
        'ticketPriceOnwards': true,
        'price': 500,
        'contactPhone': '07700 900123',
        'whatsAppNumber': '+44 7700 900123',
        'link1Url': 'tickets.example.com/diwali',
        'link1DisplayName': 'Buy tickets',
        'link2Url': '',
        'link3Url': 'https://example.com/info',
        'organiserName': 'Leeds ISOC',
        'userId': {'_id': 'u1', 'name': 'Priya', 'avatar': 'https://cdn/x.png'},
        'alcoholServed': false,
      });
      expect(e.id, 'e1');
      expect(e.categoryLabel, 'Cultural');
      expect(e.bannerImage, 'https://settledhub.com/uploads/diwali.jpg');
      expect(e.date, DateTime(2026, 12, 12));
      expect(e.whenLabel, '12 Dec 2026, 7:00 PM');
      expect(e.whereLabel, 'Town Hall, Leeds');
      expect(e.ageLimit, 18);
      expect(e.priceLabel, '£5.00 onwards');
      expect(e.whatsAppUri.toString(), 'https://wa.me/447700900123');
      expect(e.links.map((l) => l.label), ['Buy tickets', 'https://example.com/info']);
      expect(e.links.first.url.toString(), 'https://tickets.example.com/diwali');
      expect(e.organiserLabel, 'Priya');
      expect(e.hasPassesInfo, isTrue);
    });

    test('tolerates a bare list payload with missing fields', () {
      final e = EventItem.fromJson({'_id': 'e2', 'userId': 'u1', 'ageLimit': 0, 'capacity': '0'});
      expect(e.title, 'Untitled event');
      expect(e.isFree, isTrue, reason: 'schema default');
      expect(e.priceLabel, 'Free');
      expect(e.ageLimit, isNull);
      expect(e.capacity, isNull);
      expect(e.links, isEmpty);
      expect(e.hasPassesInfo, isFalse);
      expect(e.organiserLabel, 'Organiser');
      expect(e.whenLabel, '');
    });

    test('price is pence, shown with pence like the website', () {
      expect(EventItem.fromJson({'_id': 'a', 'isFree': false, 'price': 1250}).priceLabel, '£12.50');
      expect(EventItem.fromJson({'_id': 'a', 'isFree': false}).priceLabel, 'Price TBA');
      expect(EventItem.fromJson({'_id': 'a', 'isOnline': true, 'venue': 'x'}).whereLabel, 'Online Event');
    });

    test('unknown categories still read well', () {
      expect(EventItem.fromJson({'_id': 'a', 'category': 'FOOD_DRINK'}).categoryLabel, 'Food & Drink');
      expect(EventItem.fromJson({'_id': 'a', 'category': 'BOAT_PARTY'}).categoryLabel, 'Boat party');
    });
  });

  group('EventFilters', () {
    test('default query asks for upcoming events by date', () {
      final q = const EventFilters().toQuery();
      expect(q['sort'], 'date_asc');
      expect(q['dateFrom'], isNull);
      expect(q['dateTo'], isNull);
      expect(q['freeOnly'], isNull);
    });

    test('builds the website query names and values', () {
      final q = EventFilters(
        search: 'diwali',
        category: 'CULTURAL',
        city: 'Leeds',
        freeOnly: true,
        onlineOnly: true,
        dateFrom: DateTime(2026, 12, 1),
        dateTo: DateTime(2026, 12, 31),
        sort: 'title_asc',
      ).toQuery();
      expect(q, {
        'search': 'diwali',
        'category': 'CULTURAL',
        'city': 'Leeds',
        'freeOnly': 'true',
        'onlineOnly': 'true',
        'dateFrom': '2026-12-01',
        'dateTo': '2026-12-31',
        'sort': 'title_asc',
      });
    });

    test('a "to" date alone is paired with today so past events stay hidden', () {
      final q = EventFilters(dateTo: DateTime(2027, 1, 5)).toQuery(today: DateTime(2026, 12, 11, 15));
      expect(q['dateFrom'], '2026-12-11');
      expect(q['dateTo'], '2027-01-05');
    });

    test('active count and empty', () {
      expect(const EventFilters().isEmpty, isTrue);
      expect(const EventFilters(category: 'SPORTS').activeCount, 0);
      expect(const EventFilters(category: 'SPORTS').isEmpty, isFalse);
      expect(EventFilters(city: 'Leeds', freeOnly: true, dateFrom: DateTime(2026)).activeCount, 3);
      final kept = const EventFilters(
        search: 'x',
        category: 'SPORTS',
      ).withSheet(city: null, freeOnly: false, onlineOnly: true, dateFrom: null, dateTo: null, sort: 'date_desc');
      expect(kept.search, 'x');
      expect(kept.category, 'SPORTS');
      expect(kept.activeCount, 2);
    });
  });

  test('events and explore are public; events are saveable', () {
    expect(RouteNames.isPublicPath('/explore'), isTrue);
    expect(RouteNames.isPublicPath('/events'), isTrue);
    expect(RouteNames.isPublicPath('/events/abc'), isTrue);
    expect(RouteNames.eventDetailPath('abc'), '/events/abc');
    expect(SavedType.event.api, 'EVENT');
  });

  group('EventsListCubit', () {
    late _MockEvents repo;
    setUp(() => repo = _MockEvents());

    blocTest<EventsListCubit, EventsListState>(
      'loads, then pages until total is reached',
      build: () {
        when(() => repo.list(filters: any(named: 'filters'), page: 1)).thenAnswer((_) async => _page(['a'], limit: 1));
        when(
          () => repo.list(filters: any(named: 'filters'), page: 2),
        ).thenAnswer((_) async => _page(['a', 'b'], page: 2, limit: 1));
        return EventsListCubit(repo);
      },
      act: (c) async {
        await c.load();
        await c.loadMore();
        await c.loadMore();
      },
      verify: (c) {
        expect(c.state.items.map((e) => e.id), ['a', 'b'], reason: 'duplicates dropped');
        expect(c.state.hasMore, isFalse);
        verify(() => repo.list(filters: any(named: 'filters'), page: 2)).called(1);
      },
    );

    test('a slow earlier response does not overwrite a newer filter', () async {
      final slow = Completer<Paged<EventItem>>();
      when(() => repo.list(filters: const EventFilters(category: 'SPORTS'), page: 1)).thenAnswer((_) => slow.future);
      when(
        () => repo.list(filters: const EventFilters(category: 'SOCIAL'), page: 1),
      ).thenAnswer((_) async => _page(['social'], total: 1));
      final cubit = EventsListCubit(repo);
      final first = cubit.load(filters: const EventFilters(category: 'SPORTS'));
      await cubit.load(filters: const EventFilters(category: 'SOCIAL'));
      slow.complete(_page(['sports'], total: 1));
      await first;
      expect(cubit.state.items.single.id, 'social');
      expect(cubit.state.filters.category, 'SOCIAL');
      await cubit.close();
    });

    blocTest<EventsListCubit, EventsListState>(
      'shows the error and keeps filters',
      build: () {
        when(() => repo.list(filters: any(named: 'filters'), page: 1)).thenThrow(Exception('offline'));
        return EventsListCubit(repo);
      },
      act: (c) => c.setCategory('SPORTS'),
      verify: (c) {
        expect(c.state.error, contains('offline'));
        expect(c.state.loading, isFalse);
        expect(c.state.filters.category, 'SPORTS');
      },
    );
  });

  testWidgets('events page lists events and the empty state offers clear filters', (tester) async {
    final repo = _MockEvents();
    when(() => repo.list(filters: const EventFilters(), page: 1)).thenAnswer(
      (_) async => Paged(
        items: [
          EventItem.fromJson({
            '_id': 'e1',
            'title': 'Diwali Night',
            'date': '2026-12-12T00:00:00Z',
            'time': '7pm',
            'isFree': true,
            'city': 'Leeds',
            'venue': 'Town Hall',
          }),
        ],
        total: 1,
        page: 1,
        limit: 20,
      ),
    );
    when(
      () => repo.list(filters: const EventFilters(category: 'SPORTS'), page: 1),
    ).thenAnswer((_) async => const Paged<EventItem>(items: [], total: 0, page: 1, limit: 20));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EventsListPage(cubit: EventsListCubit(repo)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Diwali Night'), findsOneWidget);
    expect(find.text('12 Dec 2026, 7pm'), findsOneWidget);
    expect(find.text('Town Hall, Leeds'), findsOneWidget);
    expect(find.text('1 event found'), findsOneWidget);

    await tester.tap(find.text('Sports'));
    await tester.pumpAndSettle();
    expect(find.text('No events found'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });
}
