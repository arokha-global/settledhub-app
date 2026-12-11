import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/detail_widgets.dart';

/// Airport pickup (website: /airport-pickup). Sign-in only, like the website.
class AirportPickupPage extends StatelessWidget {
  const AirportPickupPage({super.key});

  static const _links = [
    ('FlixBus', 'https://www.flixbus.co.uk'),
    ('National Express', 'https://www.nationalexpress.com'),
    ('RailAir', 'https://www.railair.com/'),
    ('Citymapper', 'https://citymapper.com'),
  ];

  static const _steps = [
    ('Step 1', 'Submit your trip details — airport, flight, passengers, and drop-off address.'),
    ('Step 2', 'Our team reviews your request and works to match you with a suitable driver.'),
    ('Step 3', 'We contact you within 24 hours with next steps. SettledHub does not operate the trip itself.'),
  ];

  static const _trust = [
    (
      'Request-based matching',
      'You submit one form; we handle driver matching offline — no browsing or booking a specific driver in the app.',
    ),
    ('24-hour response', 'You will receive an email confirmation and hear from us within 24 hours about your request.'),
    (
      'We coordinate, not operate',
      'SettledHub helps new arrivals request airport pickup; the trip is arranged after we contact you.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Airport pickup')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Semantics(
            header: true,
            child: Text('Airport pickup for new arrivals in the UK', style: theme.textTheme.headlineSmall),
          ),
          const SizedBox(height: 8),
          Text(
            'Request an airport pickup. Submit your trip details and we will get back to you within 24 hours. '
            'SettledHub coordinates requests — we do not operate the trip or take payment for the ride.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.push(RouteNames.airportPickupRequest),
            icon: const Icon(Icons.flight_land),
            label: const Text('Submit a request'),
          ),
          for (final (title, body) in _trust)
            Card(
              margin: const EdgeInsets.only(top: 12),
              child: ListTile(
                title: Text(title, style: theme.textTheme.titleMedium),
                subtitle: Text(body),
              ),
            ),
          const SectionTitle('How it works'),
          for (final (i, (title, body)) in _steps.indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: context.colors.primaryLight,
                child: Text(
                  '${i + 1}',
                  style: TextStyle(color: context.colors.primary, fontWeight: FontWeight.w800),
                ),
              ),
              title: Text(title),
              subtitle: Text(body),
            ),
          const SizedBox(height: 12),
          const InfoNotice(
            title: 'Before you submit',
            points: [
              'Please provide accurate trip details (flight, time, passengers) on the request form.',
              'You must be signed in so we can email you a confirmation and follow up within 24 hours.',
              'SettledHub coordinates pickup requests; we do not operate the trip itself or take payment for the ride.',
            ],
          ),
          const SectionTitle('Shared transport Services'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (name, url) in _links)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new, size: 16),
                  label: Text(name),
                  onPressed: () => openExternal(context, Uri.parse(url)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'These are external services. SettledHub is not affiliated with or responsible for them.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
