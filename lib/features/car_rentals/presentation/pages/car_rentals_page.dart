import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../../shared/widgets/paged_browse_view.dart';
import '../../../accommodation/presentation/widgets/accommodation_card.dart';
import '../../data/models/car_listing.dart';
import '../cubit/car_rentals_cubit.dart';

/// Cars for rent and sale (website: /car-rentals). Public.
class CarRentalsPage extends StatelessWidget {
  const CarRentalsPage({super.key, this.cubit});

  final CarRentalsCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PagedListCubit<CarListing, CarFilters>>(
      create: (_) => (cubit ?? CarRentalsCubit())..load(),
      child: Builder(
        builder: (context) {
          final c = context.read<PagedListCubit<CarListing, CarFilters>>() as CarRentalsCubit;
          return Scaffold(
            appBar: AppBar(title: const Text('Cars for Rent/Sales')),
            body: PagedBrowseView<CarListing, CarFilters>(
              searchHint: 'Search make or model...',
              onSearch: c.search,
              noun: ('car', 'cars'),
              chips: [for (final m in CarMode.values) BrowseChip(m.name, m.label)],
              selectedChip: (f) => f.mode.name,
              onChip: (v) => c.setMode(CarMode.values.byName(v!)),
              activeFilterCount: (f) => f.activeCount,
              onOpenFilters: (f) async {
                final result = await showModalBottomSheet<CarFilters>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => _CarFilterSheet(initial: f),
                );
                if (result != null) c.applyFilters(result);
              },
              isFiltered: (f) => !f.isEmpty,
              onClearFilters: () => c.applyFilters(CarFilters(mode: c.state.filters.mode)),
              emptyIcon: Icons.directions_car_outlined,
              emptyTitle: 'No cars found',
              emptyMessage: 'Try adjusting your filters or switch the listing type to Both.',
              skeletonHeight: 220,
              itemBuilder: (context, car) => _CarCard(
                car: car,
                showType: c.state.filters.mode == CarMode.both,
                onTap: () => context.push(RouteNames.carDetailPath(car.id), extra: car),
              ),
              footer: const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 24), child: LicenceNotice()),
            ),
          );
        },
      ),
    );
  }
}

/// "UK Driving Licence Information" box from the website.
class LicenceNotice extends StatelessWidget {
  const LicenceNotice({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const InfoNotice(
        title: 'UK Driving Licence Information',
        points: [
          'If you hold a non-UK driving licence, it may be valid in the UK for up to 12 months from when you '
              'become resident — rules vary by country. After this period, you may need to exchange or retake your '
              'test via the DVLA. You can apply for a provisional licence online at gov.uk.',
        ],
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () =>
              openExternal(context, Uri.parse('https://www.gov.uk/apply-first-provisional-driving-licence')),
          child: const Text('Apply on gov.uk'),
        ),
      ),
    ],
  );
}

class _CarCard extends StatelessWidget {
  const _CarCard({required this.car, required this.showType, required this.onTap});

  final CarListing car;
  final bool showType;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final specs = [
      if (car.seats != null) '${car.seats} seats',
      ?car.fuelLabel,
      ?car.city,
      if (!car.isRent && car.mileage != null) '${car.mileageLabel!.replaceAll(' miles', '')} mi',
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  car.coverPhoto == null
                      ? ColoredBox(
                          color: context.colors.surfaceMuted,
                          child: Center(
                            child: Icon(Icons.directions_car_outlined, size: 40, color: context.colors.textTertiary),
                          ),
                        )
                      : ListingImage(url: car.coverPhoto),
                  if (car.transmissionLabel != null)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _Tag(car.transmissionLabel!, Colors.white, context.colors.textPrimary),
                    ),
                  if (showType)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: car.isRent
                          ? const _Tag('For Rent', Color(0xFF059669), Colors.white)
                          : const _Tag('For Sale', Color(0xFFD97706), Colors.white),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(car.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(specs.join(' · '), style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Text(
                    car.priceLabel,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.bg, this.fg);
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
    child: Text(
      text,
      style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class _CarFilterSheet extends StatefulWidget {
  const _CarFilterSheet({required this.initial});
  final CarFilters initial;

  @override
  State<_CarFilterSheet> createState() => _CarFilterSheetState();
}

class _CarFilterSheetState extends State<_CarFilterSheet> {
  late String? _city = widget.initial.city;
  late String? _transmission = widget.initial.transmission;
  late String? _fuel = widget.initial.fuelType;
  late int? _seats = widget.initial.seats;
  late String _sort = widget.initial.sort;
  late int? _maxDaily = widget.initial.maxDailyPounds;
  late int? _maxBuy = widget.initial.maxBuyPounds;
  late int? _yearMin = widget.initial.yearMin;
  late int? _yearMax = widget.initial.yearMax;
  late int? _maxMileage = widget.initial.maxMileage;
  late bool _mot = widget.initial.motValid;

  CarMode get _mode => widget.initial.mode;

  CarFilters get _result => CarFilters(
    mode: _mode,
    search: widget.initial.search,
    city: _city,
    transmission: _transmission,
    fuelType: _fuel,
    seats: _seats,
    sort: _sort,
    maxDailyPounds: _maxDaily,
    maxBuyPounds: _maxBuy,
    yearMin: _yearMin,
    yearMax: _yearMax,
    maxMileage: _maxMileage,
    motValid: _mot,
  );

  Widget _drop<T>(String label, T? value, Map<T, String> options, ValueChanged<T?> onChanged, {String any = 'Any'}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<T?>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            DropdownMenuItem<T?>(value: null, child: Text(any)),
            for (final e in options.entries) DropdownMenuItem<T?>(value: e.key, child: Text(e.value)),
          ],
          onChanged: onChanged,
        ),
      );

  /// Slider that reads "Any …" at its cap, where the filter is off.
  Widget _cap(String title, int? value, int cap, int step, String Function(int) label, ValueChanged<int?> onChanged) {
    final theme = Theme.of(context);
    final v = (value ?? cap).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleSmall),
        Slider(
          value: v,
          max: cap.toDouble(),
          divisions: cap ~/ step,
          semanticFormatterCallback: (x) => x >= cap ? 'Any' : label(x.round()),
          onChanged: (x) => onChanged(x >= cap ? null : x.round()),
        ),
        Text(value == null ? 'Any' : label(value), style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final year = DateTime.now().year;
    final years = {for (var i = 0; i < 20; i++) year - i: '${year - i}'};
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filters', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            _drop<String>(
              'City',
              _city,
              {for (final c in kCarCities) c: c},
              (v) => setState(() => _city = v),
              any: 'All cities',
            ),
            _drop<String>('Transmission', _transmission, kCarTransmissions, (v) => setState(() => _transmission = v)),
            _drop<String>('Fuel Type', _fuel, kCarFuelTypes, (v) => setState(() => _fuel = v)),
            _drop<int>('Seats', _seats, {for (final s in kCarSeatOptions) s: '$s+'}, (v) => setState(() => _seats = v)),
            if (_mode == CarMode.rent)
              _cap(
                'Max Price Per Day',
                _maxDaily,
                kCarMaxDailyPounds,
                5,
                (p) => 'Up to £$p/day',
                (v) => setState(() => _maxDaily = v),
              ),
            if (_mode == CarMode.buy) ...[
              _cap('Max Price', _maxBuy, kCarMaxBuyPounds, 500, (p) => 'Up to £$p', (v) => setState(() => _maxBuy = v)),
              Row(
                children: [
                  Expanded(child: _drop<int>('Year from', _yearMin, years, (v) => setState(() => _yearMin = v))),
                  const SizedBox(width: 12),
                  Expanded(child: _drop<int>('Year to', _yearMax, years, (v) => setState(() => _yearMax = v))),
                ],
              ),
              _cap(
                'Max Mileage',
                _maxMileage,
                kCarMaxMileage,
                5000,
                (m) => 'Up to $m miles',
                (v) => setState(() => _maxMileage = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Valid MOT only'),
                value: _mot,
                onChanged: (v) => setState(() => _mot = v),
              ),
            ],
            if (_mode == CarMode.both)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Choose Rent or Sell to filter by price, year, mileage or MOT.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            Text('Sort by', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kCarSorts.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _sort == e.key,
                    onSelected: (_) => setState(() => _sort = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, widget.initial.cleared()),
                    child: const Text('Clear all'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _result),
                    child: const Text('Show results'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
