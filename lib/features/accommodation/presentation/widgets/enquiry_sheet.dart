import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../data/repositories/accommodation_repository.dart';

/// Enquiry form. [onSend] posts it; pops `true` when sent.
class EnquirySheet extends StatefulWidget {
  const EnquirySheet({super.key, required this.title, required this.user, required this.onSend, this.availableFrom, this.room});

  final String title;

  /// Suggested move-in date when it is still ahead.
  final DateTime? availableFrom;

  /// The room type asked about, if any.
  final String? room;
  final UserEntity user;
  final Future<void> Function(EnquiryRequest request) onSend;

  @override
  State<EnquirySheet> createState() => _EnquirySheetState();
}

class _EnquirySheetState extends State<EnquirySheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone ?? '');
  final _message = TextEditingController();
  DateTime? _moveIn;
  bool _sending = false;
  String? _error;
  bool _dateMissing = false;

  @override
  void initState() {
    super.initState();
    final available = widget.availableFrom;
    if (available != null && available.isAfter(DateTime.now())) _moveIn = available;
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _message]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveIn ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() {
        _moveIn = picked;
        _dateMissing = false;
      });
    }
  }

  Future<void> _send() async {
    final valid = _formKey.currentState!.validate();
    setState(() => _dateMissing = _moveIn == null);
    if (!valid || _moveIn == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSend(
        EnquiryRequest(
          fullName: _name.text,
          email: _email.text,
          phone: _phone.text,
          moveInDate: _moveIn!,
          message: _message.text,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Enquire about this place', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text([widget.title, ?widget.room].join(' · '), style: theme.textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 20),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                ),
              AppTextField(controller: _name, label: 'Full name', validator: Validators.name),
              const SizedBox(height: 14),
              AppTextField(
                controller: _email,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _phone,
                label: 'Phone',
                hint: '+44 7…',
                keyboardType: TextInputType.phone,
                validator: Validators.ukPhone,
              ),
              const SizedBox(height: 14),
              Text('Move-in date', style: theme.textTheme.titleMedium?.copyWith(fontSize: 14)),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  side: BorderSide(color: _dateMissing ? theme.colorScheme.error : theme.dividerColor),
                ),
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(_moveIn == null ? 'Choose a date' : Formatters.date(_moveIn)),
              ),
              if (_dateMissing)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text('Choose your move-in date',
                      style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _message,
                label: 'Message (optional)',
                hint: 'Tell the host a little about yourself',
                maxLines: 4,
                maxLength: 1000,
              ),
              const SizedBox(height: 8),
              AppButton(label: 'Send enquiry', loading: _sending, onPressed: _send),
            ],
          ),
        ),
      ),
    );
  }
}
