import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/models/pickup_request.dart';
import '../cubit/pickup_request_cubit.dart';

/// "Request a driver" (website: /airport-pickup/request). Same fields, options and messages.
class PickupRequestPage extends StatelessWidget {
  const PickupRequestPage({super.key, this.cubit});

  final PickupRequestCubit? cubit;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthBloc>().state;
    final name = auth is AuthAuthenticated ? auth.user.name : null;
    return BlocProvider(
      create: (_) => cubit ?? PickupRequestCubit(name: name),
      child: _RequestForm(initialName: name ?? ''),
    );
  }
}

class _RequestForm extends StatefulWidget {
  const _RequestForm({required this.initialName});
  final String initialName;

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  late final _name = TextEditingController(text: widget.initialName);
  final _city = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _scroll.dispose();
    super.dispose();
  }

  PickupRequestCubit get _cubit => context.read<PickupRequestCubit>();

  Future<void> _pickDate(DateTime? current) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: current ?? today,
      helpText: 'Arrival date',
    );
    if (d != null) _cubit.update((r) => r.copyWith(arrivalDate: d), 'arrivalDate');
  }

  Future<void> _pickTime(String? current) async {
    final parts = current?.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: parts == null
          ? const TimeOfDay(hour: 12, minute: 0)
          : TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
      helpText: 'Arrival time',
    );
    if (t != null) {
      final v = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      _cubit.update((r) => r.copyWith(arrivalTime: v), 'arrivalTime');
    }
  }

  Future<void> _showSent(PickupRequestState s) async {
    final signedIn = context.read<AuthBloc>().state is AuthAuthenticated;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request received'),
        content: Text(
          'We received your request for a driver and will get back to you shortly, within 24 hours'
          '${signedIn ? '. A confirmation email has been sent to your account email.' : ' using the contact details you provided.'}'
          '${s.reference == null ? '' : '\n\nReference: ${s.reference}'}',
        ),
        actions: [
          if (signedIn)
            TextButton(
              onPressed: () => openExternal(ctx, Uri.parse('${AppConfig.websiteUrl}/dashboard/bookings')),
              child: const Text('View my requests'),
            ),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
        ],
      ),
    );
    if (mounted) Navigator.of(context).maybePop();
  }

  Widget _field(
    String label,
    String? error,
    ValueChanged<String> onChanged, {
    TextEditingController? controller,
    String? hint,
    String? helper,
    TextInputType? keyboard,
    int maxLines = 1,
    int? maxLength,
    List<TextInputFormatter>? formatters,
    TextCapitalization caps = TextCapitalization.none,
    Widget? suffix,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboard,
      maxLines: maxLines,
      maxLength: maxLength,
      inputFormatters: formatters,
      textCapitalization: caps,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        errorText: error,
        suffixIcon: suffix,
      ),
    ),
  );

  Widget _section(String title, List<Widget> children, {String? subtitle}) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (subtitle != null) Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PickupRequestCubit, PickupRequestState>(
      listenWhen: (a, b) =>
          !a.sent && b.sent ||
          a.request.dropoffCity != b.request.dropoffCity ||
          a.errors.isEmpty && b.errors.isNotEmpty ||
          a.submitError == null && b.submitError != null,
      listener: (context, s) {
        if (_city.text != s.request.dropoffCity) _city.text = s.request.dropoffCity;
        if ((s.errors.isNotEmpty || s.submitError != null) && _scroll.hasClients) {
          _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
        if (s.sent) _showSent(s);
      },
      builder: (context, s) {
        final r = s.request;
        final e = s.errors;
        final c = _cubit;
        return Scaffold(
          appBar: AppBar(title: const Text('Request a driver')),
          body: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Tell us about your trip. We will get back to you within 24 hours.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (s.submitError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(s.submitError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              if (e.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Please fix the ${e.length == 1 ? 'highlighted field' : '${e.length} highlighted fields'}.',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ),
              _section('Trip details', subtitle: 'Arrival airport, date, and group size', [
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DropdownButtonFormField<String>(
                    initialValue: r.airport,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: 'Arrival airport *', errorText: e['airport']),
                    hint: const Text('Select airport'),
                    items: [for (final a in kUkAirports) DropdownMenuItem(value: a.code, child: Text(a.label))],
                    onChanged: (v) => c.update((x) => x.copyWith(airport: v), 'airport'),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _PickerField(
                        label: 'Arrival date *',
                        value: r.arrivalDate == null ? null : Formatters.date(r.arrivalDate),
                        error: e['arrivalDate'],
                        icon: Icons.calendar_today_outlined,
                        onTap: () => _pickDate(r.arrivalDate),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PickerField(
                        label: 'Arrival time *',
                        value: r.arrivalTime,
                        error: e['arrivalTime'],
                        icon: Icons.schedule,
                        onTap: () => _pickTime(r.arrivalTime),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _NumberDrop(
                        label: 'Passengers *',
                        value: r.passengers,
                        from: 1,
                        to: 8,
                        error: e['passengers'],
                        onChanged: (v) => c.update((x) => x.copyWith(passengers: v), 'passengers'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _NumberDrop(
                        label: 'Large luggage bags *',
                        value: r.largeBags,
                        from: 0,
                        to: 10,
                        error: e['largeBags'],
                        onChanged: (v) => c.update((x) => x.copyWith(largeBags: v), 'largeBags'),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DropdownButtonFormField<String>(
                    initialValue: r.vehicleType,
                    decoration: const InputDecoration(labelText: 'Vehicle type preference'),
                    items: [for (final v in kVehicleTypes) DropdownMenuItem(value: v, child: Text(v))],
                    onChanged: (v) => c.update((x) => x.copyWith(vehicleType: v)),
                  ),
                ),
                _field(
                  'Max budget £ (optional)',
                  null,
                  (v) => c.update((x) => x.copyWith(maxBudget: v)),
                  hint: 'e.g. 80',
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                ),
              ]),
              _section('Your personal details', [
                _field(
                  'Full name *',
                  e['passengerName'],
                  (v) => c.update((x) => x.copyWith(passengerName: v), 'passengerName'),
                  controller: _name,
                  caps: TextCapitalization.words,
                ),
                _field(
                  'Contact number *',
                  e['passengerPhone'],
                  (v) => c.update((x) => x.copyWith(passengerPhone: v), 'passengerPhone'),
                  hint: 'Include country code',
                  helper: 'Include country code. UK or international mobile is fine.',
                  keyboard: TextInputType.phone,
                ),
                _field(
                  'WhatsApp (optional)',
                  null,
                  (v) => c.update((x) => x.copyWith(passengerWhatsapp: v)),
                  hint: 'Include country code',
                  helper: 'Include country code. Many travellers use an international WhatsApp number.',
                  keyboard: TextInputType.phone,
                ),
              ]),
              _section('Flight details', [
                _field(
                  'Airline name *',
                  e['airlineName'],
                  (v) => c.update((x) => x.copyWith(airlineName: v), 'airlineName'),
                  caps: TextCapitalization.words,
                ),
                _field(
                  'Flight number *',
                  e['flightNumber'],
                  (v) => c.update((x) => x.copyWith(flightNumber: v), 'flightNumber'),
                  hint: 'e.g. BA123',
                  caps: TextCapitalization.characters,
                ),
              ]),
              _section('Drop-off details', [
                _field(
                  'Full address *',
                  e['dropOffAddress'],
                  (v) => c.update((x) => x.copyWith(dropOffAddress: v), 'dropOffAddress'),
                  keyboard: TextInputType.streetAddress,
                ),
                _field(
                  'Postcode *',
                  e['dropoffPostcode'],
                  c.setPostcode,
                  hint: 'e.g. SW1A 1AA',
                  helper: s.lookingUpPostcode ? 'Looking up address…' : null,
                  caps: TextCapitalization.characters,
                ),
                _field(
                  'City *',
                  e['dropoffCity'],
                  (v) => c.update((x) => x.copyWith(dropoffCity: v), 'dropoffCity'),
                  controller: _city,
                  caps: TextCapitalization.words,
                ),
              ]),
              _section('Additional info (optional)', [
                _field(
                  'Special requirements (max 300 characters)',
                  null,
                  (v) => c.update((x) => x.copyWith(specialRequirements: v)),
                  hint: 'e.g. wheelchair access, child seat',
                  maxLines: 3,
                  maxLength: kSpecialRequirementsMax,
                ),
                _field(
                  'Emergency contact name',
                  null,
                  (v) => c.update((x) => x.copyWith(emergencyContactName: v)),
                  caps: TextCapitalization.words,
                ),
                _field(
                  'Emergency contact phone',
                  null,
                  (v) => c.update((x) => x.copyWith(emergencyContactPhone: v)),
                  keyboard: TextInputType.phone,
                ),
              ]),
              FilledButton(
                onPressed: s.submitting ? null : c.submit,
                child: Text(s.submitting ? 'Submitting...' : 'Submit request'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.error,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String? value;
  final String? error;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, errorText: error, errorMaxLines: 2, suffixIcon: Icon(icon)),
        isEmpty: value == null,
        child: Text(value ?? ''),
      ),
    ),
  );
}

class _NumberDrop extends StatelessWidget {
  const _NumberDrop({
    required this.label,
    required this.value,
    required this.from,
    required this.to,
    required this.error,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int from;
  final int to;
  final String? error;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, errorText: error),
      items: [for (var n = from; n <= to; n++) DropdownMenuItem(value: n, child: Text('$n'))],
      onChanged: (v) => v == null ? null : onChanged(v),
    ),
  );
}
