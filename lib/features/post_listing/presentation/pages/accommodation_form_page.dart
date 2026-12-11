import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/models/listing_drafts.dart';
import '../cubit/listing_form_cubits.dart';
import '../widgets/form_widgets.dart';

/// Post or edit an accommodation listing (website: /dashboard/accommodation/new and listings/:id/edit).
class AccommodationFormPage extends StatelessWidget {
  const AccommodationFormPage({super.key, this.editId, this.cubit});

  final String? editId;
  final AccommodationFormCubit? cubit;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthBloc>().state;
    final email = auth is AuthAuthenticated ? auth.user.email : null;
    return BlocProvider(
      create: (_) => (cubit ?? AccommodationFormCubit(editId: editId, email: email))..loadForEdit(),
      child: _AccommodationForm(editing: editId != null),
    );
  }
}

class _AccommodationForm extends StatelessWidget {
  const _AccommodationForm({required this.editing});
  final bool editing;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AccommodationFormCubit, AccommodationFormState>(
      listenWhen: (a, b) => !a.status.done && b.status.done || a.status.submitError != b.status.submitError,
      listener: (context, s) {
        final m = ScaffoldMessenger.of(context);
        if (s.status.done) {
          m.showSnackBar(
            SnackBar(content: Text(editing ? 'Listing updated.' : 'Accommodation listing submitted for review.')),
          );
          Navigator.of(context).pop(true);
        } else if (s.status.submitError != null) {
          m.showSnackBar(SnackBar(content: Text(s.status.submitError!)));
        }
      },
      builder: (context, s) {
        final c = context.read<AccommodationFormCubit>();
        if (s.status.loading || s.status.loadError != null) {
          return DetailLoadingScaffold(
            loading: s.status.loading,
            error: s.status.loadError,
            onRetry: c.loadForEdit,
            notFound: 'Accommodation not found',
          );
        }
        final busy = s.status.submitting;
        return PopScope(
          canPop: !busy,
          child: Scaffold(
            appBar: AppBar(title: Text(editing ? 'Edit accommodation' : 'Post Accommodation')),
            body: Column(
              children: [
                _StepHeader(step: s.step, onTap: busy ? null : c.goTo),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Semantics(
                        header: true,
                        child: Text(kAccommodationSteps[s.step], style: Theme.of(context).textTheme.titleLarge),
                      ),
                      const SizedBox(height: 16),
                      ..._stepFields(context, s, c, busy),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(
                      children: [
                        if (s.step > 0)
                          Expanded(
                            child: OutlinedButton(onPressed: busy ? null : c.back, child: const Text('Back')),
                          ),
                        if (s.step > 0) const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: busy ? null : (s.isLastStep ? c.submit : c.next),
                            child: Text(
                              busy
                                  ? s.status.submitLabel
                                  : s.isLastStep
                                  ? (editing ? 'Save changes' : 'Submit Listing')
                                  : 'Next',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _stepFields(BuildContext context, AccommodationFormState s, AccommodationFormCubit c, bool busy) {
    final d = s.draft;
    final e = s.errors;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    final money = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    switch (s.step) {
      case 0:
        return [
          OptionDropdown(
            label: 'I am a',
            options: kPosterTypes,
            value: d.posterType,
            onChanged: (v) => c.update((x) => x.copyWith(posterType: v)),
          ),
          OptionDropdown(
            label: 'Intent',
            options: kIntents,
            value: d.intent,
            onChanged: (v) => c.update((x) => x.copyWith(intent: v)),
          ),
          DraftField(
            label: 'Contact Email',
            hint: 'your.email@example.com',
            value: d.contactEmail,
            error: e['contactEmail'],
            keyboard: TextInputType.emailAddress,
            onChanged: (v) => c.update((x) => x.copyWith(contactEmail: v), 'contactEmail'),
          ),
          DraftField(
            label: 'Contact Phone Number',
            hint: '+44 7700 900000',
            value: d.contactPhone,
            error: e['contactPhone'],
            keyboard: TextInputType.phone,
            onChanged: (v) => c.update((x) => x.copyWith(contactPhone: v), 'contactPhone'),
          ),
        ];
      case 1:
        return [
          DraftField(
            label: 'Title',
            hint: 'e.g., Cozy Studio near UCD',
            value: d.title,
            error: e['title'],
            caps: TextCapitalization.sentences,
            onChanged: (v) => c.update((x) => x.copyWith(title: v), 'title'),
          ),
          OptionDropdown(
            label: 'Property Type',
            hint: 'Select type',
            options: kPropertyTypes,
            value: d.propertyType,
            error: e['propertyType'],
            onChanged: (v) => c.update((x) => x.copyWith(propertyType: v), 'propertyType'),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DraftField(
                  label: 'Bedrooms',
                  hint: '1',
                  value: d.bedrooms,
                  error: e['bedrooms'],
                  keyboard: TextInputType.number,
                  formatters: digits,
                  onChanged: (v) => c.update((x) => x.copyWith(bedrooms: v), 'bedrooms'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DraftField(
                  label: 'Bathrooms',
                  hint: '1',
                  value: d.bathrooms,
                  error: e['bathrooms'],
                  keyboard: TextInputType.number,
                  formatters: digits,
                  onChanged: (v) => c.update((x) => x.copyWith(bathrooms: v), 'bathrooms'),
                ),
              ),
            ],
          ),
          DraftField(
            label: 'Floor',
            hint: 'e.g., Ground, 1st, 2nd',
            value: d.floor,
            onChanged: (v) => c.update((x) => x.copyWith(floor: v)),
          ),
          OptionDropdown(
            label: 'Furnished Status',
            hint: 'Select status',
            options: kFurnished,
            value: d.furnished,
            error: e['furnished'],
            onChanged: (v) => c.update((x) => x.copyWith(furnished: v), 'furnished'),
          ),
          OptionDropdown(
            label: 'Refurbished Status',
            hint: 'Select status',
            options: kRefurbished,
            value: d.refurbished,
            allowNone: true,
            onChanged: (v) => c.update((x) => x.copyWith(refurbished: v)),
          ),
          DraftField(
            label: 'Description',
            hint: 'Describe the property in detail...',
            value: d.description,
            error: e['description'],
            maxLines: 6,
            caps: TextCapitalization.sentences,
            onChanged: (v) => c.update((x) => x.copyWith(description: v), 'description'),
          ),
        ];
      case 2:
        return [
          DraftField(
            label: 'Street Address',
            hint: 'e.g., 26 Hagley Rd W',
            value: d.street,
            error: e['street'],
            keyboard: TextInputType.streetAddress,
            onChanged: (v) => c.update((x) => x.copyWith(street: v), 'street'),
          ),
          DraftField(
            label: 'Postcode',
            hint: 'e.g., B67 5EY',
            value: d.postcode,
            error: e['postcode'] ?? s.postcodeError,
            helper: s.lookingUpPostcode ? 'Looking up address…' : null,
            caps: TextCapitalization.characters,
            onChanged: c.setPostcode,
          ),
          DraftField(
            label: 'District / Area (Optional)',
            hint: 'e.g., Edgbaston, Soho',
            value: d.district,
            onChanged: (v) => c.update((x) => x.copyWith(district: v)),
          ),
          DraftField(
            label: 'City / Town',
            hint: 'e.g., Watford, Birmingham',
            value: d.city,
            error: e['city'],
            caps: TextCapitalization.words,
            onChanged: (v) => c.update((x) => x.copyWith(city: v), 'city'),
          ),
          DraftField(
            label: 'County / Region',
            hint: 'e.g., Hertfordshire, West Midlands',
            value: d.region,
            caps: TextCapitalization.words,
            onChanged: (v) => c.update((x) => x.copyWith(region: v)),
          ),
          DraftField(
            label: 'Nearest University',
            hint: 'e.g., University of Birmingham, UCL',
            value: d.nearestUni,
            caps: TextCapitalization.words,
            onChanged: (v) => c.update((x) => x.copyWith(nearestUni: v)),
          ),
        ];
      case 3:
        final weekly = num.tryParse(d.monthlyRent);
        return [
          DraftField(
            label: 'Monthly Rent (£)',
            hint: '950',
            value: d.monthlyRent,
            error: e['monthlyRent'],
            helper: weekly == null || weekly <= 0
                ? null
                : 'Shown to renters as about ${Formatters.perWeek((weekly / 4.33 * 100).round() / 100)}',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            formatters: money,
            onChanged: (v) => c.update((x) => x.copyWith(monthlyRent: v), 'monthlyRent'),
          ),
          DraftField(
            label: 'Deposit (£)',
            hint: '950',
            value: d.deposit,
            error: e['deposit'],
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            formatters: money,
            onChanged: (v) => c.update((x) => x.copyWith(deposit: v), 'deposit'),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: InkWell(
              onTap: () async {
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final first = d.availableFrom != null && d.availableFrom!.isBefore(today) ? d.availableFrom! : today;
                final picked = await showDatePicker(
                  context: context,
                  firstDate: first,
                  lastDate: today.add(const Duration(days: 730)),
                  initialDate: d.availableFrom ?? today,
                  helpText: 'Available From',
                );
                if (picked != null) c.update((x) => x.copyWith(availableFrom: picked), 'availableFrom');
              },
              child: InputDecorator(
                isEmpty: d.availableFrom == null,
                decoration: InputDecoration(
                  labelText: 'Available From',
                  errorText: e['availableFrom'],
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                ),
                child: Text(d.availableFrom == null ? '' : Formatters.date(d.availableFrom)),
              ),
            ),
          ),
          OptionDropdown(
            label: 'Minimum Lease',
            hint: 'Select duration',
            options: kMinLease,
            value: d.minLease,
            error: e['minLease'],
            onChanged: (v) => c.update((x) => x.copyWith(minLease: v), 'minLease'),
          ),
          ChipGroup(
            label: 'Bills Included',
            options: kBills,
            selected: d.billsIncluded,
            onChanged: (v) => c.update((x) => x.copyWith(billsIncluded: v)),
          ),
        ];
      case 4:
        return [
          ChipGroup(
            label: 'Amenities',
            options: kAmenities,
            selected: d.amenities,
            onChanged: (v) => c.update((x) => x.copyWith(amenities: v)),
          ),
          PhotoPickerGrid(
            photos: d.photos,
            max: kMaxAccommodationPhotos,
            error: e['photos'],
            enabled: !busy,
            onAdd: c.addPhotos,
            onRemove: c.removePhoto,
          ),
        ];
      default:
        return [
          const InfoNotice(
            title: 'Review Summary',
            points: [
              'Please review all the details before submitting. Your listing will be reviewed by our team before going live.',
            ],
          ),
          const SizedBox(height: 12),
          _ReviewLine('Title', d.title),
          _ReviewLine('Intent', _label(kIntents, d.intent)),
          _ReviewLine(
            'Property',
            [_label(kPropertyTypes, d.propertyType), '${d.bedrooms} bed', '${d.bathrooms} bath'].join(' · '),
          ),
          _ReviewLine(
            'Address',
            [d.street, d.district, d.city, d.postcode.toUpperCase()].where((x) => x.trim().isNotEmpty).join(', '),
          ),
          _ReviewLine('Rent', d.monthlyRent.isEmpty ? '' : '£${d.monthlyRent}/month · Deposit £${d.deposit}'),
          _ReviewLine('Available from', Formatters.date(d.availableFrom)),
          _ReviewLine('Minimum lease', _label(kMinLease, d.minLease)),
          _ReviewLine('Photos', '${d.photos.length}'),
          _ReviewLine('Contact', [d.contactEmail, d.contactPhone].where((x) => x.trim().isNotEmpty).join(' · ')),
          if (d.documentUrls.isNotEmpty) _ReviewLine('Documents', '${d.documentUrls.length} attached'),
          const SizedBox(height: 8),
          Text(
            'Supporting documents (lease template, certificates) can be added on the website.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ];
    }
  }

  static String _label(List<(String, String)> options, String v) =>
      options.where((o) => o.$1 == v).map((o) => o.$2).firstOrNull ?? v;
}

class _ReviewLine extends StatelessWidget {
  const _ReviewLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Expanded(child: Text(value.trim().isEmpty ? '—' : value)),
      ],
    ),
  );
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.onTap});
  final int step;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Step ${step + 1} of ${kAccommodationSteps.length}', style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < kAccommodationSteps.length; i++)
                Expanded(
                  child: Semantics(
                    label:
                        '${kAccommodationSteps[i]}${i < step
                            ? ', done'
                            : i == step
                            ? ', current'
                            : ''}',
                    button: i < step,
                    child: GestureDetector(
                      onTap: i < step && onTap != null ? () => onTap!(i) : null,
                      child: Container(
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i <= step ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
