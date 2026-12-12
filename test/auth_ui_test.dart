import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/auth/presentation/widgets/auth_widgets.dart';

void main() {
  testWidgets('auth header shows eyebrow, serif title and description', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: AuthHeader(eyebrow: 'Welcome back', title: 'Sign In', description: 'Enter your credentials'),
        ),
      ),
    );
    expect(find.text('WELCOME BACK'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Sign In'));
    expect(title.style?.fontFamily, AppTheme.displayFontFamily);
    expect(find.text('Enter your credentials'), findsOneWidget);
  });
}
