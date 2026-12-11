import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/accommodation/data/models/accommodation_model.dart';
import 'package:settledhub_app/features/accommodation/presentation/widgets/accommodation_card.dart';
import 'package:settledhub_app/features/advisory/data/models/adviser.dart';
import 'package:settledhub_app/features/advisory/presentation/pages/advisers_page.dart';
import 'package:settledhub_app/features/blog/data/models/blog_post.dart';
import 'package:settledhub_app/features/blog/presentation/pages/blog_list_page.dart';
import 'package:settledhub_app/features/events/data/models/event_model.dart';
import 'package:settledhub_app/features/events/presentation/widgets/event_card.dart';
import 'package:settledhub_app/features/jobs/data/models/job_model.dart';
import 'package:settledhub_app/features/jobs/presentation/widgets/job_card.dart';
import 'package:settledhub_app/features/marketplace/data/models/marketplace_item.dart';
import 'package:settledhub_app/features/marketplace/presentation/pages/marketplace_list_page.dart';
import 'package:settledhub_app/features/marketplace/presentation/widgets/marketplace_card.dart';

const _long = 'Spacious double room with ensuite bathroom close to the university and city centre';

/// [child] on a small phone (360 x 740) with the system text size at [scale].
Future<void> _pumpScaled(WidgetTester tester, Widget child, {double scale = 2}) async {
  tester.view.physicalSize = const Size(360 * 3, 740 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: c!,
      ),
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();
}

void main() {
  final cards = <String, Widget>{
    'accommodation': AccommodationCard(
      item: Accommodation.fromJson({
        '_id': 'a1',
        'title': _long,
        'rentPerWeek': 1250,
        'propertyType': 'shared_house',
        'bedrooms': 4,
        'bathrooms': 2,
        'billsIncluded': ['Internet'],
        'address': {'city': 'Newcastle upon Tyne', 'postcode': 'NE1 7RU'},
      }),
      onTap: () {},
    ),
    'job': JobCard(
      job: Job.fromJson({
        '_id': 'j1',
        'title': 'Part-time Customer Service Assistant (Weekends and Evenings)',
        'companyName': 'Northern Hospitality Group Limited',
        'location': 'Birmingham City Centre',
        'jobType': 'PART_TIME',
        'salary': {'min': 11.44, 'max': 13.5, 'period': 'hour'},
        'visaSponsorship': true,
      }),
      onTap: () {},
    ),
    'event': EventCard(
      event: EventItem.fromJson({
        '_id': 'e1',
        'title': 'International Students Welcome Evening and Networking Social',
        'category': 'networking',
        'city': 'Manchester',
        'startDate': '2027-01-20T18:00:00Z',
        'price': 0,
      }),
      onTap: () {},
    ),
    'blog': BlogPostCard(
      post: BlogPost.fromJson({
        'blogId': 'b1',
        'slug': 'opening-a-uk-bank-account',
        'heading': 'How to open a UK bank account as an international student in your first week',
        'excerpt': _long,
        'categoryName': 'Money and Banking',
        'author': 'SettledHub Editorial Team',
      }),
    ),
    'adviser': AdviserCard(
      adviser: Adviser.fromJson({
        '_id': 'd1',
        'displayName': 'Dr Alexandra Featherstonehaugh-Montgomery',
        'professionalRole': 'Senior Immigration Solicitor',
        'category': 'IMMIGRATION',
        'city': 'London',
        'languages': ['English', 'Hindi', 'Tamil', 'Malayalam'],
        'specialisms': ['Student visas', 'Graduate route', 'Skilled worker'],
        'sessionModes': ['Online', 'In person'],
        'ratePounds': 80,
      }),
    ),
  };

  for (final MapEntry(key: name, value: card) in cards.entries) {
    testWidgets('$name card fits a small phone at 200% text', (tester) async {
      await _pumpScaled(tester, SingleChildScrollView(padding: const EdgeInsets.all(16), child: card));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('marketplace grid cards fit at 200% text', (tester) async {
    final item = MarketplaceItem.fromJson({
      '_id': 'm1',
      'title': 'IKEA MALM double bed frame with two storage boxes, barely used',
      'price': 4500,
      'condition': 'like-new',
      'city': 'Sheffield',
      'category': 'furniture',
    });
    await _pumpScaled(
      tester,
      Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid.builder(
                itemCount: 4,
                gridDelegate: marketplaceGridDelegate(context),
                itemBuilder: (_, _) => MarketplaceCard(item: item, onTap: () {}),
              ),
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
