import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/repositories/saved_repository.dart';

/// Heart button for an app bar. Loads whether [id] is saved, toggles it
/// optimistically, and sends signed-out users to sign in (then back to [returnTo]).
class SaveButton extends StatefulWidget {
  const SaveButton({super.key, required this.type, required this.id, required this.returnTo, this.repository});

  final SavedType type;
  final String id;
  final String returnTo;
  final SavedRepository? repository;

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  late final SavedRepository _repo = widget.repository ?? SavedRepository.instance;
  bool _saved = false;
  bool _busy = false;

  bool get _signedIn => context.read<AuthBloc>().state is AuthAuthenticated;

  @override
  void initState() {
    super.initState();
    if (_signedIn) _load();
  }

  Future<void> _load() async {
    try {
      final ids = await _repo.ids(widget.type);
      if (mounted) setState(() => _saved = ids.contains(widget.id));
    } catch (_) {
      // Not knowing the saved state is fine; the heart just starts empty.
    }
  }

  Future<void> _toggle() async {
    if (!_signedIn) {
      context.push(RouteNames.signInFrom(widget.returnTo));
      return;
    }
    setState(() {
      _busy = true;
      _saved = !_saved;
    });
    try {
      await _repo.toggle(widget.type, widget.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saved = !_saved);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _saved ? 'Remove from saved' : 'Save',
      onPressed: _busy ? null : _toggle,
      icon: Icon(_saved ? Icons.favorite : Icons.favorite_border, color: _saved ? context.colors.error : null),
    );
  }
}
