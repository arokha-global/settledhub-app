import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

/// Typing this word enables the delete button, so a stray tap can't remove an account.
const String kDeleteConfirmWord = 'DELETE';

/// Asks for confirmation, deletes the account and signs out. Returns true when it was deleted.
Future<bool> showDeleteAccountDialog(BuildContext context) async {
  final auth = context.read<AuthBloc>();
  final deleted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(value: auth, child: const DeleteAccountDialog()),
  );
  return deleted == true;
}

class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  bool get _confirmed => _confirm.text.trim().toUpperCase() == kDeleteConfirmWord;

  Future<void> _delete() async {
    final auth = context.read<AuthBloc>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.repository.deleteAccount();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      auth.add(const AuthAccountDeleted());
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes your account, profile, listings, saved items, CVs and '
              'notifications. It cannot be undone.',
            ),
            const SizedBox(height: 12),
            Text(
              'Messages you’ve sent, bookings, applications, enquiries and reported problems are kept '
              'as records for the other people involved. To ask for those to be erased too, email '
              'info@settledhub.com.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text('Type $kDeleteConfirmWord to confirm', style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            TextField(
              controller: _confirm,
              enabled: !_busy,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(hintText: kDeleteConfirmWord),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: context.colors.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: context.colors.error, minimumSize: const Size(100, 44)),
          onPressed: _confirmed && !_busy ? _delete : null,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Delete account'),
        ),
      ],
    );
  }
}
