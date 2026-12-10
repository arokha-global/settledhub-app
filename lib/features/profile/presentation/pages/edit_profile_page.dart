import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/repositories/profile_repository.dart';

/// Edit name, phone, university, city and bio (PATCH /v1/users/me).
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, this.repository});

  final ProfileRepository? repository;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final ProfileRepository _repo = widget.repository ?? ProfileRepository();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _university = TextEditingController();
  final _city = TextEditingController();
  final _bio = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = context.read<AuthBloc>().state;
    if (state is AuthAuthenticated) {
      final u = state.user;
      _name.text = u.name;
      _phone.text = u.phone ?? '';
      _university.text = u.university ?? '';
      _city.text = u.city ?? '';
      _bio.text = u.bio ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _university, _city, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _repo.update(ProfileUpdate(
        name: _name.text,
        phone: _phone.text,
        university: _university.text,
        city: _city.text,
        bio: _bio.text,
      ));
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthUserRefreshRequested());
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(AppStrings.profileSaved)));
      context.pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            AppTextField(controller: _name, label: 'Full name', validator: Validators.name),
            const SizedBox(height: 14),
            AppTextField(controller: _phone, label: 'Phone', keyboardType: TextInputType.phone),
            const SizedBox(height: 14),
            AppTextField(controller: _university, label: 'University'),
            const SizedBox(height: 14),
            AppTextField(controller: _city, label: 'City'),
            const SizedBox(height: 14),
            AppTextField(
              controller: _bio,
              label: 'About you',
              maxLines: 4,
              maxLength: AppConfig.maxBioLength,
            ),
            const SizedBox(height: 12),
            AppButton(label: 'Save changes', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
