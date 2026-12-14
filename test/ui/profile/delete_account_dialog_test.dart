import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:opfan/core/auth/blocs/index.dart';
import 'package:opfan/core/auth/models/user_model.dart';
import 'package:opfan/features/profile/presentation/widgets/delete_account_dialog.dart';

import '../../testable_widget.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

final _alice = UserModel(
  uid: 'alice',
  email: 'alice@example.com',
  displayName: 'Alice',
  emailVerified: true,
  providerId: 'google.com',
  createdAt: DateTime(2024),
  lastSignIn: DateTime(2024),
);

const _openDialog = 'open dialog';

void main() {
  late _MockAuthBloc authBloc;
  late StreamController<AuthState> states;
  late Future<AuthDeleteAccountFailure?> result;

  setUp(() {
    authBloc = _MockAuthBloc();
    states = StreamController<AuthState>();
    whenListen(
      authBloc,
      states.stream,
      initialState: AuthAuthenticated(user: _alice),
    );
  });

  tearDown(() => states.close());

  // AuthBloc sits above MaterialApp in the app, so a dialog route finds it.
  Future<void> openDialog(
    WidgetTester tester, {
    Locale locale = const Locale('en', 'US'),
  }) async {
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: getTestableWidget(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => result = DeleteAccountDialog.show(context),
              child: const Text(_openDialog),
            ),
          ),
          locale: locale,
        ),
      ),
    );
    await tester.tap(find.text(_openDialog));
    await tester.pumpAndSettle();
  }

  FilledButton confirmButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton));

  group('DeleteAccountDialog behaviour', () {
    testWidgets('keeps the delete button disabled until the word is typed', (
      tester,
    ) async {
      await openDialog(tester);

      expect(confirmButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'delet');
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), ' delete ');
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNotNull);
    });

    testWidgets('dispatches the deletion once confirmed', (tester) async {
      await openDialog(tester);
      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pump();

      await tester.tap(find.text('Delete my account'));
      await tester.pump();

      verify(() => authBloc.add(const AuthDeleteAccount())).called(1);
    });

    testWidgets('cannot be popped while the account is being deleted', (
      tester,
    ) async {
      await openDialog(tester);

      states.add(const AuthDeletingAccount());
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(DeleteAccountDialog), findsOneWidget);

      states.add(AuthAuthenticated(user: _alice));
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(DeleteAccountDialog), findsNothing);
    });

    testWidgets('accepts the Portuguese confirmation word in pt', (
      tester,
    ) async {
      await openDialog(tester, locale: const Locale('pt'));

      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'excluir');
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNotNull);
    });

    testWidgets('closes with the failure when the deletion is refused', (
      tester,
    ) async {
      await openDialog(tester);

      states.add(
        const AuthDeleteAccountFailed(AuthDeleteAccountFailure.cancelled),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DeleteAccountDialog), findsNothing);
      expect(await result, AuthDeleteAccountFailure.cancelled);
    });

    testWidgets('closes without a failure once the account is deleted', (
      tester,
    ) async {
      await openDialog(tester);

      states.add(const AuthAccountDeleted());
      await tester.pumpAndSettle();

      expect(find.byType(DeleteAccountDialog), findsNothing);
      expect(await result, isNull);
    });
  });
}
