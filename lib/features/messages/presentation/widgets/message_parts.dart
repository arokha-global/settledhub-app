import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/messages_models.dart';
import '../../data/messages_repository.dart';

class ParticipantAvatar extends StatelessWidget {
  const ParticipantAvatar({
    super.key,
    required this.name,
    this.url,
    this.radius = 22,
  });

  final String name;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: c.primaryLight,
      foregroundImage: url == null ? null : CachedNetworkImageProvider(url!),
      child: Text(
        initial,
        style: TextStyle(color: c.primary, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class ModuleBadge extends StatelessWidget {
  const ModuleBadge({super.key, required this.module});

  final MessageModule module;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        module.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: c.textSecondary,
        ),
      ),
    );
  }
}

/// "Message the owner" on listing pages (website: MessageOwnerButton). Hidden on
/// the viewer's own listing; signed-out visitors sign in and come back.
class MessageOwnerButton extends StatelessWidget {
  const MessageOwnerButton({
    super.key,
    required this.module,
    required this.listingId,
    required this.listingTitle,
    required this.ownerId,
    required this.returnPath,
    this.label = 'Message the owner',
    this.repository,
  });

  final MessageModule module;
  final String listingId;
  final String listingTitle;
  final String? ownerId;
  final String returnPath;
  final String label;
  final MessagesRepository? repository;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final me = auth is AuthAuthenticated ? auth.user.id : null;
    if (me != null && ownerId != null && me == ownerId)
      return const SizedBox.shrink();
    return OutlinedButton.icon(
      icon: const Icon(Icons.chat_bubble_outline, size: 18),
      label: Text(label),
      onPressed: () {
        if (me == null) {
          context.push(RouteNames.signInFrom(returnPath));
          return;
        }
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _MessageOwnerSheet(
            title: label,
            module: module,
            listingId: listingId,
            listingTitle: listingTitle,
            repository: repository ?? MessagesRepository(),
            messenger: ScaffoldMessenger.of(context),
            router: GoRouter.of(context),
          ),
        );
      },
    );
  }
}

class _MessageOwnerSheet extends StatefulWidget {
  const _MessageOwnerSheet({
    required this.title,
    required this.module,
    required this.listingId,
    required this.listingTitle,
    required this.repository,
    required this.messenger,
    required this.router,
  });

  final String title;
  final MessageModule module;
  final String listingId;
  final String listingTitle;
  final MessagesRepository repository;
  final ScaffoldMessengerState messenger;
  final GoRouter router;

  @override
  State<_MessageOwnerSheet> createState() => _MessageOwnerSheetState();
}

class _MessageOwnerSheetState extends State<_MessageOwnerSheet> {
  final _text = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final error = messageBodyError(_text.text);
    if (error != null) return setState(() => _error = error);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final threadId = await widget.repository.start(
        module: widget.module,
        listingId: widget.listingId,
        text: _text.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.messenger.showSnackBar(
        SnackBar(
          content: const Text(
            'Message sent. You’ll get a notification when they reply.',
          ),
          action: SnackBarAction(
            label: 'Open conversation',
            onPressed: () =>
                widget.router.push(RouteNames.messageThreadPath(threadId)),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = sendErrorMessage(
            e,
            'We couldn’t send your message. Please try again.',
          );
        });
      }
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Your message goes to their SettledHub inbox. Your email and phone number stay private.',
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textTertiary),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'About this listing',
                  style: TextStyle(fontSize: 12, color: c.textTertiary),
                ),
                const SizedBox(height: 2),
                Text(widget.listingTitle, style: theme.textTheme.titleSmall),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('Your message', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          TextField(
            controller: _text,
            minLines: 4,
            maxLines: 8,
            maxLength: kMaxMessageLength,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Introduce yourself and ask your question.',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: Text(_sending ? 'Sending…' : 'Send message'),
          ),
        ],
      ),
    );
  }
}
