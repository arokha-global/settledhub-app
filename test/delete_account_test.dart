import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/auth/data/datasources/google_id_token_source.dart';
import 'package:settledhub_app/features/auth/domain/entities/user_entity.dart';
import 'package:settledhub_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:settledhub_app/features/profile/presentation/widgets/delete_account_dialog.dart';

class _MockRepo extends Mock implements AuthRepository {}

class _MockGoogle extends Mock implements GoogleIdTokenSource {}

const _user = UserEntity(id: 'u1', email: 'asha@example.com', name: 'Asha Patel');

Future<(AuthBloc, _MockRepo)> _pump(WidgetTester tester) async {
  final repo = _MockRepo();
  when(() => repo.restoreSession()).thenAnswer((_) async => _user);
  final auth = AuthBloc(repo, _MockGoogle())..add(const AuthCheckRequested());
  addTearDown(auth.close);
  await tester.pumpWidget(
    BlocProvider<AuthBloc>.value(
      value: auth,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(onPressed: () => showDeleteAccountDialog(context), child: const Text('open')),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(auth.state, const AuthAuthenticated(_user));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return (auth, repo);
}

FilledButton _deleteButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Delete account'));

void main() {
  testWidgets('delete stays disabled until DELETE is typed, then removes the account', (tester) async {
    final (auth, repo) = await _pump(tester);
    when(() => repo.deleteAccount()).thenAnswer((_) async {});

    expect(_deleteButton(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'delet');
    await tester.pump();
    expect(_deleteButton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'delete');
    await tester.pump();
    expect(_deleteButton(tester).onPressed, isNotNull, reason: 'case does not matter');
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    verify(() => repo.deleteAccount()).called(1);
    expect(find.byType(AlertDialog), findsNothing);
    expect(auth.state, const AuthUnauthenticated());
  });

  testWidgets('a failed delete keeps the account and shows why', (tester) async {
    final (auth, repo) = await _pump(tester);
    when(() => repo.deleteAccount()).thenThrow(ApiException('No internet connection.'));

    await tester.enterText(find.byType(TextField), 'DELETE');
    await tester.pump();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    expect(find.text('No internet connection.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(auth.state, const AuthAuthenticated(_user));
  });

  testWidgets('cancel closes without deleting', (tester) async {
    final (_, repo) = await _pump(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    verifyNever(() => repo.deleteAccount());
  });
}
