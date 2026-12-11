import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/app_router.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/json.dart';
import 'package:settledhub_app/core/utils/formatters.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:settledhub_app/features/jobs/data/models/job_model.dart';
import 'package:settledhub_app/features/jobs/data/repositories/jobs_repository.dart';
import 'package:settledhub_app/features/jobs/presentation/cubit/jobs_list_cubit.dart';
import 'package:settledhub_app/features/jobs/presentation/pages/job_apply_page.dart';
import 'package:settledhub_app/features/marketplace/data/models/marketplace_item.dart';

class _MockJobs extends Mock implements JobsRepository {}

Job _job(String id) => Job(id: id, title: 'Job $id');

void main() {
  setUpAll(() => registerFallbackValue(const JobFilters()));

  group('Job', () {
    test('parses detail payload', () {
      final j = Job.fromJson({
        '_id': 'j1',
        'title': 'Barista',
        'companyName': 'Bean Co',
        'location': 'Leeds',
        'workAddress': {'districtArea': 'Headingley', 'cityTown': 'Leeds', 'postcode': 'LS6 1AA'},
        'jobType': 'PART_TIME',
        'salary': {'min': 11.44, 'max': 12.5, 'currency': 'GBP'},
        'visaSponsorship': true,
        'applicationDeadline': '2026-12-01T00:00:00.000Z',
        'customQuestions': ['Weekend availability?', ''],
        'userId': {'_id': 'u1', 'name': 'Hiring Manager'},
        'employerContactEmail': 'hidden@bean.co',
      });
      expect(j.jobTypeLabel, 'Part-time');
      expect(j.workArea, 'Headingley, Leeds, LS6 1AA');
      expect(j.salaryLabel, '£11.44 – £12.50/hr');
      expect(j.customQuestions, ['Weekend availability?']);
      expect(j.postedBy, 'Hiring Manager');
      expect(j.deadlinePassed(DateTime(2026, 12, 11)), isTrue);
      expect(j.deadlinePassed(DateTime(2026, 12, 1)), isFalse);
    });

    test('salary labels', () {
      Job s(Map<String, dynamic> salary) => Job.fromJson({'_id': 'x', 'title': 't', 'salary': salary});
      expect(s({'min': 24000, 'max': 28000}).salaryLabel, '£24k – £28k');
      expect(s({'min': 30000}).salaryLabel, '£30k');
      expect(s({'min': 28500, 'max': 28500}).salaryLabel, '£28.5k');
      expect(s({'isCompetitive': true}).salaryLabel, 'Competitive');
      expect(s({}).salaryLabel, isNull);
      expect(s({'min': 40000, 'currency': 'EUR'}).salaryLabel, 'EUR 40000');
    });
  });

  group('Apply', () {
    test('CV checks and MIME types', () {
      expect(const CvFile(name: 'cv.PDF', path: '/x', size: 1000).problem, isNull);
      expect(const CvFile(name: 'cv.pdf', path: '/x', size: 1000).mimeType, 'application/pdf');
      expect(const CvFile(name: 'cv.docx', path: '/x', size: 1).mimeType,
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
      expect(const CvFile(name: 'cv.exe', path: '/x', size: 1).problem, isNotNull);
      expect(const CvFile(name: 'cv.pdf', path: '/x', size: 6 * 1024 * 1024).problem, 'CV must be 5 MB or smaller');
      expect(const CvFile(name: 'cv.pdf', size: 10).problem, isNotNull);
    });

    test('form fields match the website', () {
      final app = JobApplication(
        fullName: ' Asha Patel ',
        email: 'asha@uni.ac.uk',
        phone: '07123456789',
        rightToWork: 'current_visa',
        visaType: 'graduate',
        earliestStartDate: DateTime(2027, 1, 4, 18),
        cv: const CvFile(name: 'cv.pdf', path: '/x', size: 10),
        coverLetter: '  ',
        linkedinUrl: 'https://linkedin.com/in/asha',
        customAnswers: const ['Yes, weekends', 'Two years'],
      );
      final f = app.fields();
      expect(f['fullName'], 'Asha Patel');
      expect(f['earliestStartDate'], '2027-01-04T00:00:00.000Z');
      expect(f.containsKey('coverLetterText'), isFalse);
      expect(f.containsKey('visaType'), isFalse, reason: 'visa type only goes with visa_required');
      expect(f['linkedinUrl'], 'https://linkedin.com/in/asha');
      expect(jsonDecode(f['customAnswers']!), {'0': 'Yes, weekends', '1': 'Two years'});
    });

    test('phone and url validation', () {
      expect(JobApplyPage.ukPhone('07123 456789'), isNull);
      expect(JobApplyPage.ukPhone('+447123456789'), isNull);
      expect(JobApplyPage.ukPhone('12345'), isNotNull);
      expect(JobApplyPage.optionalUrl(''), isNull);
      expect(JobApplyPage.optionalUrl('https://example.com'), isNull);
      expect(JobApplyPage.optionalUrl('example.com'), isNotNull);
    });
  });

  group('Marketplace', () {
    test('prices are pence', () {
      expect(Formatters.pence(1250), '£12.50');
      expect(Formatters.pence(4500), '£45');
      expect(Formatters.pence(0), 'Free');
      final item = MarketplaceItem.fromJson({
        '_id': 'm1',
        'title': 'Desk',
        'price': 4500,
        'condition': 'Like New',
        'category': 'furniture',
        'city': 'Bristol',
        'photos': ['/uploads/d.jpg'],
        'whatsAppNumber': '+44 7700 900123',
        'linkUrl': 'example.com/desk',
      });
      expect(item.priceLabel, '£45');
      expect(item.conditionLabel, 'Like New');
      expect(item.categoryLabel, 'Furniture');
      expect(item.photos.single, 'https://settledhub.com/uploads/d.jpg');
      expect(item.whatsAppUri.toString(), 'https://wa.me/447700900123');
      expect(item.linkUri.toString(), 'https://example.com/desk');
      expect(item.hasContact, isTrue);
    });

    test('condition slugs map to labels', () {
      expect(MarketplaceItem.fromJson({'_id': 'x', 'condition': 'like-new'}).conditionLabel, 'Like New');
    });

    test('filters convert max price to pence', () {
      const f = MarketplaceFilters(category: 'books', conditions: {'good', 'fair'}, maxPricePounds: 50);
      final q = f.toQuery();
      expect(q['maxPrice'], 5000);
      expect(q['condition'], 'fair,good');
      expect(q['category'], 'books');
      expect(f.activeCount, 2);
      final reset = f.withSheet(conditions: {}, maxPricePounds: null, city: '  ', sort: 'newest');
      expect(reset.category, 'books');
      expect(reset.city, isNull);
      expect(reset.activeCount, 0);
    });
  });

  test('calendar dates keep their day', () {
    expect(J.dateOnly('2026-12-01T00:00:00.000Z'), DateTime(2026, 12, 1));
    expect(J.dateOnly('2026-12-01'), DateTime(2026, 12, 1));
    expect(J.dateOnly(null), isNull);
  });

  test('CursorPage', () {
    final p = CursorPage.fromJson({
      'data': [
        {'_id': '1', 'title': 'A'},
      ],
      'meta': {'cursor': 'abc', 'limit': 20},
    }, Job.fromJson);
    expect(p.hasMore, isTrue);
    expect(CursorPage.fromJson({'data': [], 'meta': {'limit': 20}}, Job.fromJson).hasMore, isFalse);
  });

  test('jobs and marketplace are public, messages are not', () {
    const out = AuthUnauthenticated();
    expect(authRedirect(out, Uri.parse('/jobs/abc/apply')), isNull);
    expect(authRedirect(out, Uri.parse('/marketplace/m1')), isNull);
    expect(authRedirect(out, Uri.parse(RouteNames.messages)), RouteNames.signInFrom(RouteNames.messages));
  });

  group('JobsListCubit', () {
    late _MockJobs repo;
    setUp(() => repo = _MockJobs());

    blocTest<JobsListCubit, JobsListState>(
      'pages with the cursor and stops when it runs out',
      build: () {
        when(() => repo.list(filters: any(named: 'filters'), cursor: any(named: 'cursor', that: isNull)))
            .thenAnswer((_) async => CursorPage(items: [_job('1'), _job('2')], nextCursor: '2'));
        when(() => repo.list(filters: any(named: 'filters'), cursor: any(named: 'cursor', that: equals('2'))))
            .thenAnswer((_) async => CursorPage(items: [_job('2'), _job('3')]));
        return JobsListCubit(repo);
      },
      act: (c) async {
        await c.load();
        await c.loadMore();
        await c.loadMore(); // no-op: no cursor left
      },
      verify: (c) {
        expect(c.state.items.map((j) => j.id), ['1', '2', '3']);
        expect(c.state.hasMore, isFalse);
        verify(() => repo.list(filters: any(named: 'filters'), cursor: any(named: 'cursor', that: equals('2')))).called(1);
      },
    );

    blocTest<JobsListCubit, JobsListState>(
      'job type filter reloads from the start',
      build: () {
        when(() => repo.list(filters: any(named: 'filters'), cursor: any(named: 'cursor')))
            .thenAnswer((_) async => CursorPage(items: [_job('9')]));
        return JobsListCubit(repo);
      },
      act: (c) => c.setJobType('INTERNSHIP'),
      verify: (c) {
        expect(c.state.filters.jobType, 'INTERNSHIP');
        verify(() => repo.list(filters: const JobFilters(jobType: 'INTERNSHIP'), cursor: null)).called(1);
      },
    );
  });
}
