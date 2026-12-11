import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/features/advisory/data/models/adviser.dart';
import 'package:settledhub_app/features/advisory/data/repositories/advisory_repository.dart';
import 'package:settledhub_app/features/advisory/presentation/cubit/advisers_cubit.dart';
import 'package:settledhub_app/features/financial_resources/data/models/financial_guide.dart';
import 'package:settledhub_app/features/financial_resources/data/models/financial_guides_content.dart';
import 'package:settledhub_app/features/financial_resources/data/repositories/financial_resources_repository.dart';
import 'package:settledhub_app/features/financial_resources/presentation/cubit/financial_cubits.dart';
import 'package:settledhub_app/features/financial_resources/presentation/pages/financial_guide_page.dart';

import 'helpers/signed_out.dart';

class _MockAdvisory extends Mock implements AdvisoryRepository {}

class _MockFinancial extends Mock implements FinancialResourcesRepository {}

Adviser _a(
  String id, {
  String category = 'LEGAL',
  String? sub,
  double rate = 80,
  String city = 'London',
  List<String> langs = const ['English'],
  List<String> modes = const ['Video Call'],
}) => Adviser.fromJson({
  '_id': id,
  'displayName': 'Adviser $id',
  'professionalRole': 'Solicitor',
  'category': category,
  'finSubType': ?sub,
  'ratePounds': rate,
  'city': city,
  'languages': langs,
  'sessionModes': modes,
});

void main() {
  group('Adviser parsing', () {
    test('tolerates missing fields', () {
      final a = Adviser.fromJson({'_id': 'x'});
      expect(a.displayName, 'Adviser');
      expect(a.kind, isNull);
      expect(a.languages, isEmpty);
      expect(a.firmLabel, 'Firm not listed');
      expect(a.contactEmail, isNull);
    });

    test('kind, labels and rate units follow the website', () {
      final legal = _a('1', rate: 120);
      expect(legal.kind, AdviserKind.legal);
      expect(legal.categoryLabel, 'Legal Adviser');
      expect(legal.rateLabel, '£120/hr');
      final imm = _a('2', category: 'financial', sub: 'immigration', rate: 49.5);
      expect(imm.kind, AdviserKind.immigration);
      expect(imm.categoryLabel, 'Immigration Adviser');
      expect(imm.rateLabel, '£49.50/session');
      expect(_a('3', category: 'FINANCIAL').kind, AdviserKind.financial);
      expect(_a('4', category: 'CAREER').categoryLabel, 'Career Mentor');
    });

    test('location skips blanks; firm label', () {
      final a = Adviser.fromJson({
        '_id': 'x',
        'district': 'Holborn',
        'city': 'London',
        'region': ' ',
        'isIndependent': true,
        'firmName': 'Acme',
      });
      expect(a.locationLabel, 'Holborn, London');
      expect(a.firmLabel, 'Independent Adviser');
    });

    test('query values pick the tab like the website', () {
      expect(AdviserKind.fromQuery(null), AdviserKind.legal);
      expect(AdviserKind.fromQuery('financial'), AdviserKind.financial);
      expect(AdviserKind.fromQuery('financial', 'immigration'), AdviserKind.immigration);
      expect(AdviserKind.fromQuery('career'), AdviserKind.career);
      expect(AdviserKind.career.languages, isNot(contains('Malayalam')));
      expect(AdviserKind.legal.languages, contains('Malayalam'));
    });
  });

  group('AdviserFilters', () {
    final rows = [
      _a('1', rate: 60, langs: ['Hindi', 'English']),
      _a('2', rate: 150, city: 'Leeds', modes: ['In-Person']),
      _a('3', category: 'FINANCIAL', sub: 'FINANCIAL'),
      _a('4', category: 'FINANCIAL', sub: 'IMMIGRATION'),
    ];

    test('tab, language, mode, city and price', () {
      List<String> ids(AdviserFilters f) => rows.where(f.matches).map((a) => a.id).toList();
      expect(ids(const AdviserFilters()), ['1', '2']);
      expect(ids(const AdviserFilters(language: 'Hindi')), ['1']);
      expect(ids(const AdviserFilters(mode: 'In-Person')), ['2']);
      expect(ids(const AdviserFilters(city: 'Leeds')), ['2']);
      expect(ids(const AdviserFilters(maxRate: 100)), ['1']);
      expect(ids(const AdviserFilters(maxRate: 200)), ['1', '2'], reason: 'the cap means no limit');
      expect(ids(const AdviserFilters(kind: AdviserKind.immigration)), ['4']);
      expect(ids(const AdviserFilters(search: 'adviser 2')), ['2']);
    });

    test('active count and tab switch', () {
      const f = AdviserFilters(language: 'Hindi', city: 'Leeds', maxRate: 200, search: 'x');
      expect(f.activeCount, 2);
      final career = f.withKind(AdviserKind.career);
      expect(career.activeCount, 0);
      expect(career.search, 'x');
    });
  });

  group('AdvisersCubit', () {
    test('loads once and filters on the client', () async {
      final repo = _MockAdvisory();
      when(repo.list).thenAnswer((_) async => [_a('1'), _a('2', category: 'CAREER')]);
      final cubit = AdvisersCubit(repository: repo, kind: AdviserKind.career);
      await cubit.load();
      expect(cubit.state.visible.map((a) => a.id), ['2']);
      cubit.setKind(AdviserKind.legal);
      expect(cubit.state.visible.map((a) => a.id), ['1']);
      verify(repo.list).called(1);
      await cubit.close();
    });

    test('ignores a stale response', () async {
      final repo = _MockAdvisory();
      var calls = 0;
      when(repo.list).thenAnswer((_) async {
        final n = ++calls;
        await Future<void>.delayed(Duration(milliseconds: n == 1 ? 30 : 1));
        return [_a('$n')];
      });
      final cubit = AdvisersCubit(repository: repo);
      final first = cubit.load();
      await cubit.load();
      await first;
      expect(cubit.state.all.single.id, '2');
      await cubit.close();
    });

    test('error state keeps the message', () async {
      final repo = _MockAdvisory();
      when(repo.list).thenThrow(ApiException('Offline'));
      final cubit = AdvisersCubit(repository: repo);
      await cubit.load();
      expect(cubit.state.error, 'Offline');
      await cubit.close();
    });
  });

  group('Financial resources', () {
    test('category parsing and website paths', () {
      final c = FinancialCategory.fromJson({
        'financialCategoryId': 'c1',
        'title': 'UK Bank Accounts',
        'slug': 'uk-bank-accounts',
      });
      expect(c.ctaText, 'Learn more');
      expect(c.websitePath, '/loans/bank-accounts');
      expect(c.guide?.title, 'UK Bank Account Guide');
      final budget = FinancialCategory.fromJson({'_id': 'b', 'slug': 'budget-planner'});
      expect(budget.id, 'b');
      expect(budget.websitePath, '/loans/budget');
      expect(budget.guide, isNull, reason: 'budget planner stays on the website');
    });

    test('bundled guides cover the six static pages', () {
      expect(kFinancialGuides.map((g) => g.path), [
        'bank-accounts',
        'credit-score',
        'credit-cards',
        'emergency-support',
        'tax',
        'discounts',
      ]);
      for (final g in kFinancialGuides) {
        expect(g.sections, isNotEmpty, reason: g.path);
        expect(kCategoryPaths[g.categorySlug], g.path);
      }
      expect(FinancialGuide.byPath('emergency-support')!.offersGuidanceRequest, isTrue);
      expect(FinancialGuide.byPath('tax')!.title, 'Income & Tax Guidance');
    });

    test('guidance request: message length rule and body', () async {
      final repo = _MockFinancial();
      when(
        () => repo.requestGuidance(
          topic: any(named: 'topic'),
          message: any(named: 'message'),
          contact: any(named: 'contact'),
        ),
      ).thenAnswer((_) async {});
      final cubit = GuidanceRequestCubit(repository: repo, topic: 'Scholarships');
      expect(cubit.state.topic, 'Scholarships');
      cubit.setMessage('too short');
      await cubit.submit();
      expect(cubit.state.error, 'Please add a bit more detail (at least 10 characters).');
      cubit
        ..setMessage('I need help with rent this month')
        ..setContact('phone');
      await cubit.submit();
      expect(cubit.state.status, GuidanceStatus.sent);
      verify(
        () =>
            repo.requestGuidance(topic: 'Scholarships', message: 'I need help with rent this month', contact: 'phone'),
      ).called(1);
      await cubit.close();
    });

    test('guidance request failure shows the API message', () async {
      final repo = _MockFinancial();
      when(
        () => repo.requestGuidance(
          topic: any(named: 'topic'),
          message: any(named: 'message'),
          contact: any(named: 'contact'),
        ),
      ).thenThrow(ApiException('Too many requests'));
      final cubit = GuidanceRequestCubit(repository: repo)..setMessage('Please call me back soon');
      await cubit.submit();
      expect(cubit.state.status, GuidanceStatus.editing);
      expect(cubit.state.error, 'Too many requests');
      await cubit.close();
    });

    test('advisory and loans are public like the website', () {
      expect(RouteNames.isPublicPath('/advisory'), isTrue);
      expect(RouteNames.isPublicPath('/advisory/abc'), isTrue);
      expect(RouteNames.isPublicPath('/loans/tax'), isTrue);
    });

    testWidgets('guide page renders the text and asks guests to sign in for guidance', (tester) async {
      await tester.pumpWidget(signedOutApp(const FinancialGuidePage(path: 'emergency-support')));
      expect(find.text('University hardship funds'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sign in to request financial support guidance'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sign in to request financial support guidance'), findsOneWidget);
    });
  });
}
