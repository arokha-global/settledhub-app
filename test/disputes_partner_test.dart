import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/disputes/data/disputes_models.dart';
import 'package:settledhub_app/features/disputes/data/disputes_repository.dart';
import 'package:settledhub_app/features/disputes/presentation/disputes_pages.dart';
import 'package:settledhub_app/features/disputes/presentation/report_problem.dart';
import 'package:settledhub_app/features/notifications/presentation/notification_links.dart';
import 'package:settledhub_app/features/partner/data/partner_models.dart';
import 'package:settledhub_app/features/partner/presentation/partner_hub_page.dart';

class _MockDisputes extends Mock implements DisputesRepository {}

const _subject = DisputeSubject(
  type: DisputeType.listing,
  subjectId: 'l1',
  subjectModule: 'marketplace',
  subjectLabel: 'Desk lamp',
);

Map<String, dynamic> _disputeJson({String status = 'under_review'}) => {
  '_id': 'd1',
  'type': 'listing',
  'subjectId': 'l1',
  'subjectModule': 'marketplace',
  'subjectLabel': 'Desk lamp',
  'reason': 'not_as_described',
  'status': status,
  'description': 'The lamp arrived broken and the seller stopped replying.',
  'evidence': [
    {'url': 'https://cdn.example/x.png', 'name': 'photo.png'},
  ],
  'createdAt': '2026-12-10T09:00:00.000Z',
  'timeline': [
    {'_id': 'e1', 'kind': 'created', 'byRole': 'user', 'at': '2026-12-10T09:00:00.000Z'},
    {'_id': 'e2', 'kind': 'status', 'byRole': 'staff', 'toStatus': 'under_review', 'at': '2026-12-11T09:00:00.000Z'},
    {
      '_id': 'e3',
      'kind': 'comment',
      'byRole': 'staff',
      'message': 'We have contacted the seller.',
      'at': '2026-12-11T10:00:00.000Z',
    },
  ],
};

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    registerFallbackValue(_subject);
    registerFallbackValue(DisputeReason.other);
  });

  group('dispute models', () {
    test('case and timeline titles follow the website', () {
      final d = Dispute.fromJson(_disputeJson());
      expect(d.status, DisputeStatus.underReview);
      expect(d.reason.label, 'Not as described');
      expect(d.evidence.single.name, 'photo.png');
      expect(d.timeline.map((e) => e.title), [
        'You reported this problem',
        'Status changed to Under review',
        'SettledHub support replied',
      ]);
      expect(DisputeStatus.resolved.isClosed, isTrue);
      expect(DisputeStatus.open.isClosed, isFalse);
      expect(disputeDescriptionHint('too short'), 'At least 20 characters.');
      expect(disputeDescriptionHint('x' * 20), isNull);
    });

    test('notification links open cases', () {
      expect(appRouteForLink('/dashboard/disputes/d1'), '/dashboard/disputes/d1');
      expect(appRouteForLink('/dashboard/disputes'), '/dashboard/disputes');
    });
  });

  testWidgets('report sheet needs a reason and 20 characters, then confirms', (tester) async {
    final repo = _MockDisputes();
    when(
      () => repo.create(
        subject: any(named: 'subject'),
        reason: any(named: 'reason'),
        description: any(named: 'description'),
        evidence: any(named: 'evidence'),
      ),
    ).thenAnswer((_) async => Dispute.fromJson(_disputeJson(status: 'open')));
    await _pump(tester, ReportProblemSheet(subject: _subject, repository: repo));

    expect(find.text('Report a problem'), findsOneWidget);
    expect(find.text('Desk lamp'), findsOneWidget);
    FilledButton send() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Send report'));
    expect(send().onPressed, isNull);

    await tester.tap(find.text('What kind of problem?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Payment problem').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Too short');
    await tester.pump();
    expect(find.text('At least 20 characters.'), findsOneWidget);
    expect(send().onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'I paid a deposit and the seller never showed up.');
    await tester.pump();
    expect(send().onPressed, isNotNull);
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();

    final captured = verify(
      () => repo.create(
        subject: _subject,
        reason: captureAny(named: 'reason'),
        description: any(named: 'description'),
        evidence: any(named: 'evidence'),
      ),
    ).captured;
    expect(captured.single, DisputeReason.payment);
    expect(find.text('Thanks, we’ve got it'), findsOneWidget);
    expect(find.text('Track this case'), findsOneWidget);
  });

  testWidgets('case page shows updates and takes replies while open', (tester) async {
    final repo = _MockDisputes();
    when(() => repo.get('d1')).thenAnswer((_) async => Dispute.fromJson(_disputeJson()));
    when(
      () => repo.comment('d1', any()),
    ).thenAnswer((_) async => Dispute.fromJson(_disputeJson(status: 'resolved')..['resolutionNote'] = 'Refunded.'));
    await _pump(tester, DisputeDetailPage(id: 'd1', repository: repo));

    expect(find.text('CASE SUMMARY'), findsOneWidget);
    expect(find.text('Under review'), findsOneWidget);
    expect(find.text('We have contacted the seller.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Thanks, any news?');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Message sent.'), findsOneWidget);
    expect(find.text('Outcome'), findsOneWidget);
    expect(
      find.text('This case is closed. If you still need help, report a new problem or contact us.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('empty case list uses the website copy', (tester) async {
    final repo = _MockDisputes();
    when(() => repo.mine()).thenAnswer((_) async => (<Dispute>[], false));
    await _pump(tester, DisputesPage(repository: repo));
    expect(find.text('No reported problems'), findsOneWidget);
  });

  group('partner hub', () {
    test('reads the dashboard summary', () {
      final d = PartnerDashboard.fromJson({
        'applications': [
          {'partnerType': 'landlord', 'status': 'more_info_requested', 'businessName': 'Leeds Lets'},
        ],
        'listings': {'total': 4, 'views': 120},
        'enquiries': {'total': 9, 'last30Days': 3},
        'bookings': {'total': 0, 'upcoming': 0},
        'documentReminders': [
          {'partnerType': 'landlord', 'name': 'Insurance', 'daysLeft': 12, 'expired': false},
        ],
      });
      final a = d.applications.single;
      expect((a.typeLabel, a.statusLabel, a.actionLabel), ('Landlord', 'More information needed', 'Reply to the team'));
      expect(d.views, 120);
      expect(d.reminders.single.when, 'Expires in 12 days');
    });

    testWidgets('non-partners see how to apply', (tester) async {
      await _pump(tester, PartnerHubPage(load: () async => const PartnerDashboard()));
      expect(find.text('Reach international students across the UK'), findsOneWidget);
      expect(find.text('Airport pickup driver'), findsOneWidget);
    });

    testWidgets('partners see stats and applications', (tester) async {
      await _pump(
        tester,
        PartnerHubPage(
          load: () async => const PartnerDashboard(
            applications: [PartnerApplicationSummary(partnerType: 'store', status: 'approved')],
            listings: 2,
            views: 40,
          ),
        ),
      );
      expect(find.text('Listing views'), findsOneWidget);
      expect(find.text('40'), findsOneWidget);
      expect(find.text('Manage documents'), findsOneWidget);
      expect(find.text('Pickup bookings'), findsNothing);
    });
  });
}
