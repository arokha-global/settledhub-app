import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/accommodation/data/models/accommodation_model.dart';
import 'package:settledhub_app/features/accommodation/presentation/widgets/accommodation_card.dart';

void main() {
  testWidgets('accommodation card shows title, price, location and badges', (tester) async {
    var tapped = false;
    const item = Accommodation(
      id: 'a1',
      title: 'Ensuite near campus',
      city: 'Leeds',
      postcode: 'LS2 9JT',
      propertyType: 'PRIVATE_ROOM',
      rentPerWeek: 165,
      bedrooms: 1,
      bathrooms: 1,
      billsIncluded: ['Wifi'],
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(child: AccommodationCard(item: item, onTap: () => tapped = true)),
      ),
    ));

    expect(find.text('Ensuite near campus'), findsOneWidget);
    expect(find.text('£165/week'), findsOneWidget);
    expect(find.text('Leeds, LS2 9JT'), findsOneWidget);
    expect(find.text('Private room'), findsOneWidget);
    expect(find.text('Bills included'), findsOneWidget);

    await tester.tap(find.byType(AccommodationCard));
    expect(tapped, isTrue);
  });
}
