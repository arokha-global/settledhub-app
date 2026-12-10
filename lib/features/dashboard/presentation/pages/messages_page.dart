import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/state_views.dart';

/// Messages (website: /dashboard/messages).
///
/// The website's messages page is still a placeholder with no backend API
/// (backend-settledhub has no messages module yet), so the app matches it with
/// the same empty state. When the API lands, add a MessagesRepository under
/// features/dashboard/data and a thread list here.
class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: AppEmptyView(
        icon: Icons.chat_bubble_outline,
        title: 'No messages yet',
        message: AppStrings.messagesEmpty,
        action: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(200, 46)),
          onPressed: () => context.go(RouteNames.accommodation),
          child: const Text('Browse accommodation'),
        ),
      ),
    );
  }
}
