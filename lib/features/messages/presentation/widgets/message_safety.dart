import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../data/messages_models.dart';
import '../cubit/messages_cubits.dart';

/// Asks before blocking, then blocks. Unblocking needs no confirmation.
Future<void> confirmBlock(
  BuildContext context,
  ThreadCubit cubit,
  String name,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Block $name?'),
      content: const Text(
        'They won’t be able to send you messages, and you won’t be able to message them. '
        'We won’t tell them. You can unblock them here at any time.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Block'),
        ),
      ],
    ),
  );
  if (ok == true) await cubit.setBlocked(true);
}

Future<void> showReportMessageSheet(
  BuildContext context, {
  required ChatMessage message,
  required Future<void> Function(MessageReportReason reason, String details)
  onSubmit,
}) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ReportMessageSheet(
      message: message,
      onSubmit: onSubmit,
      messenger: messenger,
    ),
  );
}

class ReportMessageSheet extends StatefulWidget {
  const ReportMessageSheet({
    super.key,
    required this.message,
    required this.onSubmit,
    required this.messenger,
  });

  final ChatMessage message;
  final Future<void> Function(MessageReportReason reason, String details)
  onSubmit;
  final ScaffoldMessengerState messenger;

  @override
  State<ReportMessageSheet> createState() => _ReportMessageSheetState();
}

class _ReportMessageSheetState extends State<ReportMessageSheet> {
  final _details = TextEditingController();
  MessageReportReason? _reason;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_reason!, _details.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Thanks for telling us. Our team will review this message.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = e is ApiException && e.statusCode == 409
            ? 'You have already reported this message.'
            : sendErrorMessage(
                e,
                'We couldn’t send your report. Please try again.',
              );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Report this message', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Our team will see the message and who sent it. We won’t tell them you reported it.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textTertiary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.message.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<MessageReportReason>(
              initialValue: _reason,
              decoration: const InputDecoration(
                labelText: 'What’s wrong with it?',
                hintText: 'Choose one',
              ),
              items: [
                for (final r in MessageReportReason.values)
                  DropdownMenuItem(value: r, child: Text(r.label)),
              ],
              onChanged: (r) => setState(() => _reason = r),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _details,
              minLines: 2,
              maxLines: 5,
              maxLength: kMaxReportDetails,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'More details (optional)',
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: c.error)),
            ],
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _reason == null || _sending ? null : _send,
              child: Text(_sending ? 'Sending…' : 'Send report'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Replaces the composer while the other person is blocked.
class BlockedNotice extends StatelessWidget {
  const BlockedNotice({super.key, required this.name, required this.onUnblock});

  final String name;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Row(
          children: [
            Icon(Icons.block, size: 18, color: c.textTertiary),
            const SizedBox(width: 10),
            Expanded(child: Text('You’ve blocked $name.')),
            TextButton(onPressed: onUnblock, child: const Text('Unblock')),
          ],
        ),
      ),
    );
  }
}
