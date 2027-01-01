import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/dashboard/data/models/dashboard_models.dart';
import 'package:settledhub_app/features/dashboard/data/models/overview_models.dart';
import 'package:settledhub_app/features/messages/data/messages_models.dart';
import 'package:settledhub_app/features/messages/data/messages_repository.dart';
import 'package:settledhub_app/features/messages/presentation/cubit/messages_cubits.dart';
import 'package:settledhub_app/features/messages/presentation/pages/inbox_page.dart';
import 'package:settledhub_app/features/messages/presentation/pages/thread_page.dart';
import 'package:settledhub_app/features/notifications/data/notifications_models.dart';
import 'package:settledhub_app/features/notifications/data/notifications_repository.dart';
import 'package:settledhub_app/features/notifications/presentation/notification_links.dart';
import 'package:settledhub_app/features/notifications/presentation/notifications_cubits.dart';

class _MockMessages extends Mock implements MessagesRepository {}

class _MockNotifications extends Mock implements NotificationsRepository {}

Map<String, dynamic> _threadJson({
  int unread = 0,
  String preview = 'Is it still available?',
}) => {
  '_id': 't1',
  'subject': {'module': 'marketplace', 'id': 'l1', 'title': 'Desk lamp'},
  'otherParticipant': {'id': 'u2', 'name': 'Priya', 'avatar': null},
  'lastMessagePreview': preview,
  'lastMessageAt': '2026-12-12T10:30:00.000Z',
  'lastMessageMine': false,
  'unreadCount': unread,
};

ChatMessage _msg(String id, int minute, {bool mine = false}) => ChatMessage(
  id: id,
  body: 'm$id',
  createdAt: DateTime.utc(2026, 12, 12, 10, minute),
  mine: mine,
);

AppNotification _note(
  String id,
  DateTime at, {
  bool read = false,
  String type = 'listing_approved',
}) => AppNotification(
  id: id,
  type: type,
  title: 'Title $id',
  message: 'Body',
  isRead: read,
  createdAt: at,
);

void main() {
  group('messages models', () {
    test('thread summary from the API', () {
      final t = MessageThread.fromJson(_threadJson(unread: 2));
      expect(t.module, MessageModule.marketplace);
      expect(t.listingPath, '/marketplace/l1');
      expect(t.otherName, 'Priya');
      expect(t.unreadCount, 2);
      expect(t.read().unreadCount, 0);
    });

    test('body validation and send errors match the website', () {
      expect(messageBodyError('   '), 'Write a message first.');
      expect(
        messageBodyError('x' * 2001),
        'Messages can be up to 2000 characters.',
      );
      expect(messageBodyError('Hello'), isNull);
      expect(
        sendErrorMessage(
          ApiException('slow down', statusCode: 429),
          'fallback',
        ),
        'You’re sending messages quickly. Please wait a few minutes and try again.',
      );
      expect(
        sendErrorMessage(
          ApiException('You cannot message yourself', statusCode: 400),
          'fallback',
        ),
        'You cannot message yourself',
      );
      expect(sendErrorMessage(Exception('offline'), 'fallback'), 'fallback');
    });

    test('day dividers and thread times', () {
      final now = DateTime(2026, 12, 12, 18);
      expect(formatDayDivider(DateTime(2026, 12, 12, 9), now), 'Today');
      expect(formatDayDivider(DateTime(2026, 12, 11, 9), now), 'Yesterday');
      expect(formatDayDivider(DateTime(2026, 11, 3, 9), now), '3 Nov 2026');
      expect(formatThreadTime(DateTime(2026, 12, 12, 9, 5), now), '09:05');
      expect(formatThreadTime(DateTime(2026, 3, 4), now), '4 Mar');
      expect(formatThreadTime(DateTime(2025, 3, 4), now), '4 Mar 2025');
    });
  });

  group('ThreadCubit', () {
    late _MockMessages repo;
    setUp(() {
      repo = _MockMessages();
      when(
        () => repo.thread('t1'),
      ).thenAnswer((_) async => MessageThread.fromJson(_threadJson(unread: 1)));
      when(() => repo.messages('t1', before: any(named: 'before'))).thenAnswer(
        (_) async => MessagesPage([_msg('b', 2), _msg('a', 1)], hasMore: true),
      );
      when(() => repo.markRead('t1')).thenAnswer((_) async {});
    });

    test('loads oldest first and marks an unread thread read', () async {
      final c = ThreadCubit('t1', repository: repo);
      expect(await c.load(), isTrue);
      expect(c.state.messages.map((m) => m.id), ['a', 'b']);
      expect(c.state.hasMore, isTrue);
      verify(() => repo.markRead('t1')).called(1);
    });

    test(
      'sending shows the message straight away, then the server copy',
      () async {
        when(
          () => repo.send('t1', 'Hi'),
        ).thenAnswer((_) async => _msg('c', 5, mine: true));
        final c = ThreadCubit(
          't1',
          repository: repo,
          clock: () => DateTime.utc(2026, 12, 12, 10, 5),
        );
        await c.load();
        final sending = c.send('  Hi ');
        expect(c.state.messages.last.status, SendStatus.sending);
        await sending;
        expect(c.state.messages.map((m) => m.id), ['a', 'b', 'c']);
        expect(
          c.state.messages.every((m) => m.status == SendStatus.sent),
          isTrue,
        );
      },
    );

    test('a failed send can be retried or discarded', () async {
      when(
        () => repo.send('t1', 'Hi'),
      ).thenThrow(ApiException('limit', statusCode: 429));
      final c = ThreadCubit('t1', repository: repo);
      await c.load();
      await c.send('Hi');
      final failed = c.state.messages.last;
      expect(failed.status, SendStatus.failed);
      expect(
        c.state.notice,
        'You’re sending messages quickly. Please wait a few minutes and try again.',
      );

      when(
        () => repo.send('t1', 'Hi'),
      ).thenAnswer((_) async => _msg('c', 5, mine: true));
      await c.retry(failed.id);
      expect(c.state.messages.last.id, 'c');

      when(() => repo.send('t1', 'Again')).thenThrow(Exception('offline'));
      await c.send('Again');
      c.discard(c.state.messages.last.id);
      expect(c.state.messages.map((m) => m.id), ['a', 'b', 'c']);
    });

    test('load older prepends and a poll adds new replies', () async {
      final c = ThreadCubit('t1', repository: repo);
      await c.load();
      when(
        () => repo.messages('t1', before: 'a'),
      ).thenAnswer((_) async => MessagesPage([_msg('z', 0)], hasMore: false));
      await c.loadOlder();
      expect(c.state.messages.map((m) => m.id), ['z', 'a', 'b']);
      expect(c.state.hasMore, isFalse);

      when(() => repo.messages('t1')).thenAnswer(
        (_) async => MessagesPage([_msg('d', 9), _msg('b', 2)], hasMore: true),
      );
      await c.poll();
      expect(c.state.messages.map((m) => m.id), ['z', 'a', 'b', 'd']);
    });

    test('a missing conversation says so', () async {
      when(
        () => repo.thread('gone'),
      ).thenThrow(ApiException('Conversation not found', statusCode: 404));
      when(
        () => repo.messages('gone'),
      ).thenAnswer((_) async => const MessagesPage([], hasMore: false));
      final c = ThreadCubit('gone', repository: repo);
      await c.load();
      expect(c.state.error, 'This conversation is no longer available.');
    });
  });

  group('blocking and reporting', () {
    late _MockMessages repo;
    setUp(() {
      repo = _MockMessages();
      when(
        () => repo.thread('t1'),
      ).thenAnswer((_) async => MessageThread.fromJson(_threadJson()));
      when(() => repo.messages('t1', before: any(named: 'before'))).thenAnswer(
        (_) async => MessagesPage([
          _msg('b', 2, mine: true),
          _msg('a', 1),
        ], hasMore: false),
      );
    });

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ThreadPage(
            threadId: 't1',
            cubit: ThreadCubit('t1', repository: repo),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('blocking asks first, hides the composer, and can be undone', (
      tester,
    ) async {
      when(() => repo.setBlocked('t1', any())).thenAnswer((_) async {});
      await open(tester);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block Priya'));
      await tester.pumpAndSettle();
      expect(find.text('Block Priya?'), findsOneWidget);
      verifyNever(() => repo.setBlocked('t1', any()));
      await tester.tap(find.widgetWithText(FilledButton, 'Block'));
      await tester.pumpAndSettle();
      verify(() => repo.setBlocked('t1', true)).called(1);
      expect(find.byTooltip('Send message'), findsNothing);

      await tester.tap(find.text('Unblock'));
      await tester.pumpAndSettle();
      verify(() => repo.setBlocked('t1', false)).called(1);
      expect(find.byTooltip('Send message'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a failed block keeps the composer and says so', (
      tester,
    ) async {
      when(() => repo.setBlocked('t1', true)).thenThrow(Exception('offline'));
      await open(tester);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block Priya'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Block'));
      await tester.pumpAndSettle();
      expect(
        find.text('We couldn’t block this person. Please try again.'),
        findsOneWidget,
      );
      expect(find.byTooltip('Send message'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('only received messages can be reported, with a reason', (
      tester,
    ) async {
      when(
        () => repo.report(
          't1',
          'a',
          MessageReportReason.scam,
          details: any(named: 'details'),
        ),
      ).thenAnswer((_) async {});
      await open(tester);
      expect(find.text('Report'), findsOneWidget);
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      final send = find.widgetWithText(FilledButton, 'Send report');
      expect(tester.widget<FilledButton>(send).onPressed, isNull);
      await tester.tap(
        find.byType(DropdownButtonFormField<MessageReportReason>),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scam or fraud').last);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      verify(
        () => repo.report('t1', 'a', MessageReportReason.scam, details: ''),
      ).called(1);
      expect(
        find.text('Thanks for telling us. Our team will review this message.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('inbox lists conversations with unread counts', (tester) async {
    final repo = _MockMessages();
    when(() => repo.threads(page: any(named: 'page'))).thenAnswer(
      (_) async => MessagesPage([
        MessageThread.fromJson(_threadJson(unread: 3)),
      ], hasMore: false),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: InboxPage(cubit: InboxCubit(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Priya'), findsOneWidget);
    expect(find.text('Desk lamp'), findsOneWidget);
    expect(find.text('Marketplace'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('empty inbox uses the website copy', (tester) async {
    final repo = _MockMessages();
    when(
      () => repo.threads(page: any(named: 'page')),
    ).thenAnswer((_) async => const MessagesPage([], hasMore: false));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: InboxPage(cubit: InboxCubit(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No conversations yet'), findsOneWidget);
    expect(find.text('Browse accommodation'), findsOneWidget);
  });

  group('notifications', () {
    test('kinds follow the website prefixes', () {
      expect(NotificationKind.of('listing_rejected'), NotificationKind.listing);
      expect(NotificationKind.of('enquiry'), NotificationKind.message);
      expect(
        NotificationKind.of('partner_document_expiring'),
        NotificationKind.partnerDocument,
      );
      expect(
        NotificationKind.of('password_changed'),
        NotificationKind.security,
      );
      expect(NotificationKind.of('whatever'), NotificationKind.general);
      expect(NotificationKind.dispute.label, 'Reported problem');
    });

    test('day groups', () {
      final now = DateTime(2026, 12, 12, 18);
      final groups = groupByDay([
        _note('1', DateTime(2026, 12, 12, 9)),
        _note('2', DateTime(2026, 12, 12, 8)),
        _note('3', DateTime(2026, 12, 11, 8)),
        _note('4', DateTime(2026, 10, 2, 8)),
      ], now);
      expect(groups.map((g) => g.label), ['Today', 'Yesterday', '2 Oct 2026']);
      expect(groups.first.items.length, 2);
    });

    test('preferences default to on and update per channel', () {
      final p = NotificationPrefs.fromJson({
        'messages': {'inApp': true, 'email': false},
      });
      expect(
        p.get(NotificationCategory.messages, NotificationChannel.email),
        isFalse,
      );
      expect(
        p.get(NotificationCategory.listings, NotificationChannel.email),
        isTrue,
      );
      final q = p.set(
        NotificationCategory.listings,
        NotificationChannel.inApp,
        false,
      );
      expect(
        q.get(NotificationCategory.listings, NotificationChannel.inApp),
        isFalse,
      );
      expect(p == q, isFalse);
    });

    test('website links open the matching screen', () {
      expect(appRouteForLink('/dashboard/partner'), RouteNames.partnerHub);
      expect(
        appRouteForLink('/dashboard/messages?thread=abc'),
        RouteNames.messageThreadPath('abc'),
      );
      expect(appRouteForLink('/dashboard/messages'), RouteNames.messages);
      expect(
        appRouteForLink('/dashboard/listings?status=rejected'),
        RouteNames.myListings,
      );
      expect(appRouteForLink('/events/e1'), '/events/e1');
      expect(appRouteForLink('/dashboard/referrals'), isNull);
      expect(isExternalLink('https://example.com'), isTrue);
    });

    test(
      'marking read updates the count, and the Unread tab drops the item',
      () async {
        final repo = _MockNotifications();
        when(() => repo.page(1, NotificationFilter.unread)).thenAnswer(
          (_) async => NotificationsPage(
            [
              _note('1', DateTime(2026, 12, 12)),
              _note('2', DateTime(2026, 12, 12)),
            ],
            totalPages: 1,
            unreadCount: 2,
          ),
        );
        when(() => repo.markRead('1')).thenAnswer((_) async {});
        when(repo.markAllRead).thenThrow(Exception('offline'));
        final c = NotificationsCubit(repository: repo);
        await c.load(filter: NotificationFilter.unread);
        await c.markRead(c.state.items.first);
        expect(c.state.items.map((n) => n.id), ['2']);
        expect(c.state.unreadCount, 1);

        final notices = <String>[];
        final sub = c.stream.listen((s) {
          if (s.notice != null) notices.add(s.notice!);
        });
        await c.markAllRead();
        await Future<void>.delayed(Duration.zero);
        await sub.cancel();
        expect(notices, [
          'We couldn’t mark your notifications as read. Please try again.',
        ]);
        expect(c.state.items.map((n) => n.id), [
          '1',
          '2',
        ], reason: 'reloaded from the server');
      },
    );

    test('a failed mark-read rolls back only that item', () async {
      final repo = _MockNotifications();
      when(() => repo.page(1, NotificationFilter.all)).thenAnswer(
        (_) async => NotificationsPage(
          [
            _note('1', DateTime(2026, 12, 12)),
            _note('2', DateTime(2026, 12, 12)),
          ],
          totalPages: 1,
          unreadCount: 2,
        ),
      );
      when(() => repo.markRead('1')).thenThrow(Exception('offline'));
      when(() => repo.markRead('2')).thenAnswer((_) async {});
      final c = NotificationsCubit(repository: repo);
      await c.load();
      final a = c.state.items[0];
      final b = c.state.items[1];
      final first = c.markRead(a);
      await c.markRead(b);
      await first;
      expect(c.state.items.map((n) => n.isRead), [false, true]);
      expect(c.state.unreadCount, 1);
    });

    test('Unread paging after reading items does not skip any', () async {
      final repo = _MockNotifications();
      final unread = [
        for (var i = 0; i < 25; i++) _note('n$i', DateTime(2026, 12, 12)),
      ];
      when(() => repo.page(1, NotificationFilter.unread)).thenAnswer(
        (_) async => NotificationsPage(
          unread.take(20).toList(),
          totalPages: 2,
          unreadCount: 25,
          total: 25,
        ),
      );
      when(() => repo.markRead(any())).thenAnswer((_) async {});
      final c = NotificationsCubit(repository: repo);
      await c.load(filter: NotificationFilter.unread);
      for (final n in c.state.items.take(3).toList()) {
        await c.markRead(n);
      }
      final rest = unread.skip(3).toList();
      when(() => repo.page(1, NotificationFilter.unread)).thenAnswer(
        (_) async => NotificationsPage(
          rest.take(20).toList(),
          totalPages: 2,
          unreadCount: 22,
          total: 22,
        ),
      );
      await c.loadMore();
      expect(c.state.items.length, 20);
      when(() => repo.page(2, NotificationFilter.unread)).thenAnswer(
        (_) async => NotificationsPage(
          rest.skip(20).toList(),
          totalPages: 2,
          unreadCount: 22,
          total: 22,
        ),
      );
      await c.loadMore();
      expect(
        c.state.items.map((n) => n.id).toSet(),
        rest.map((n) => n.id).toSet(),
      );
      expect(c.state.hasMore, isFalse);
    });

    test('a failed next page waits for Try again', () async {
      final repo = _MockNotifications();
      when(() => repo.page(1, NotificationFilter.all)).thenAnswer(
        (_) async => NotificationsPage(
          [
            for (var i = 0; i < 20; i++)
              _note('n$i', DateTime(2026, 12, 12), read: true),
          ],
          totalPages: 2,
          unreadCount: 0,
          total: 30,
        ),
      );
      when(
        () => repo.page(2, NotificationFilter.all),
      ).thenThrow(Exception('offline'));
      final c = NotificationsCubit(repository: repo);
      await c.load();
      await c.loadMore();
      expect(c.state.moreFailed, isTrue);
      await c.loadMore();
      verify(() => repo.page(2, NotificationFilter.all)).called(1);
      await c.loadMore(retry: true);
      verify(() => repo.page(2, NotificationFilter.all)).called(1);
    });

    test('a failed preference change rolls back', () async {
      final repo = _MockNotifications();
      when(repo.prefs).thenAnswer((_) async => NotificationPrefs.allOn);
      when(repo.emailsEnabled).thenAnswer((_) async => true);
      when(
        () => repo.updatePref(
          NotificationCategory.bookings,
          NotificationChannel.email,
          false,
        ),
      ).thenThrow(Exception('offline'));
      when(() => repo.setEmailsEnabled(false)).thenAnswer((_) async {});
      final c = NotificationPrefsCubit(repository: repo);
      await c.load();
      await c.setChannel(
        NotificationCategory.bookings,
        NotificationChannel.email,
        false,
      );
      expect(
        c.state.prefs!.get(
          NotificationCategory.bookings,
          NotificationChannel.email,
        ),
        isTrue,
      );
      expect(c.state.notice, 'We couldn’t save that change. Please try again.');
      await c.setEmails(false);
      expect(c.state.emailsOn, isFalse);
      expect(c.state.notice, 'Email notifications turned off.');
    });
  });

  test('dashboard overview reads the profile checklist', () {
    final o = DashboardOverview.fromJson({
      'profile': {
        'percent': 43,
        'items': [
          {'key': 'email_verified', 'done': true},
          {'key': 'university', 'done': true},
          {'key': 'city', 'done': true},
          {'key': 'arrival_date', 'done': false},
          {'key': 'interests', 'done': false},
          {'key': 'resume', 'done': false},
          {'key': 'avatar', 'done': false},
        ],
      },
      'counts': {'unreadMessages': 2, 'unreadNotifications': 5},
    });
    expect(o.percent, 43);
    expect(o.missing.first, ProfileItem.arrivalDate);
    expect(o.missing.first.route, '/dashboard/onboarding?step=arrival');
    expect(o.summary, '4 steps left to complete your profile.');
    expect(o.unreadMessages, 2);
  });
}
