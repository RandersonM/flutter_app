import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:opfan/core/auth/blocs/index.dart';
import 'package:opfan/core/auth/models/user_model.dart';
import 'package:opfan/core/errors/app_exceptions.dart';
import 'package:opfan/core/services/auth_db/auth_service.dart';
import 'package:opfan/core/services/auth_db/i_auth_service.dart';

import '../../fakes/fake_connectivity_service.dart';

class _MockAuthService extends Mock implements IAuthService {}

final _alice = UserModel(
  uid: 'alice',
  email: 'alice@example.com',
  displayName: 'Alice',
  emailVerified: true,
  providerId: 'google.com',
  createdAt: DateTime(2024),
  lastSignIn: DateTime(2024),
  gender: 'female',
  age: 30,
  heightCm: 165,
  weightKg: 60,
  activityLevel: 'moderate',
  goal: 'maintain',
);

void main() {
  late _MockAuthService auth;

  setUp(() {
    auth = _MockAuthService();
    when(
      () => auth.profileChanges,
    ).thenAnswer((_) => const Stream<UserModel>.empty());
    when(
      () => auth.profileSyncFailures,
    ).thenAnswer((_) => const Stream<void>.empty());
    when(
      () => auth.authStatusStream,
    ).thenAnswer((_) => const Stream<AuthStatus>.empty());
    when(() => auth.currentUser).thenReturn(_alice);
    when(() => auth.isAuthenticated).thenReturn(true);
  });

  AuthBloc buildBloc() => AuthBloc(
    authService: auth,
    connectivityService: FakeConnectivityService(),
  );

  group('AuthBloc account deletion behaviour', () {
    blocTest<AuthBloc, AuthState>(
      'signs the user out once the account is deleted',
      setUp: () => when(() => auth.deleteAccount()).thenAnswer((_) async {}),
      build: buildBloc,
      seed: () => AuthAuthenticated(user: _alice),
      act: (bloc) => bloc.add(const AuthDeleteAccount()),
      expect: () => const [
        AuthDeletingAccount(),
        AuthAccountDeleted(),
        AuthUnauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'keeps the user signed in when they cancel the Google sign-in',
      setUp: () => when(
        () => auth.deleteAccount(),
      ).thenThrow(const CancelledByUserException()),
      build: buildBloc,
      seed: () => AuthAuthenticated(user: _alice),
      act: (bloc) => bloc.add(const AuthDeleteAccount()),
      expect: () => [
        const AuthDeletingAccount(),
        const AuthDeleteAccountFailed(AuthDeleteAccountFailure.cancelled),
        AuthAuthenticated(user: _alice),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'asks for a fresh sign-in when Firebase refuses the deletion',
      setUp: () => when(
        () => auth.deleteAccount(),
      ).thenThrow(const RecentSignInRequiredException()),
      build: buildBloc,
      seed: () => AuthAuthenticated(user: _alice),
      act: (bloc) => bloc.add(const AuthDeleteAccount()),
      expect: () => [
        const AuthDeletingAccount(),
        const AuthDeleteAccountFailed(AuthDeleteAccountFailure.signInAgain),
        AuthAuthenticated(user: _alice),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'reports an unknown failure without reaching the auth error screen',
      setUp: () =>
          when(() => auth.deleteAccount()).thenThrow(Exception('offline')),
      build: buildBloc,
      seed: () => AuthAuthenticated(user: _alice),
      act: (bloc) => bloc.add(const AuthDeleteAccount()),
      expect: () => [
        const AuthDeletingAccount(),
        const AuthDeleteAccountFailed(AuthDeleteAccountFailure.unknown),
        AuthAuthenticated(user: _alice),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'signs the user out when the failure left no Firebase user behind',
      setUp: () {
        when(() => auth.isAuthenticated).thenReturn(false);
        when(() => auth.deleteAccount()).thenThrow(Exception('hive locked'));
      },
      build: buildBloc,
      seed: () => AuthAuthenticated(user: _alice),
      act: (bloc) => bloc.add(const AuthDeleteAccount()),
      expect: () => const [
        AuthDeletingAccount(),
        AuthDeleteAccountFailed(AuthDeleteAccountFailure.unknown),
        AuthUnauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'falls back to the previous state when no user is stored after a failure',
      setUp: () {
        when(() => auth.currentUser).thenReturn(null);
        when(() => auth.deleteAccount()).thenThrow(Exception('offline'));
      },
      build: buildBloc,
      seed: () => AuthNeedsOnboarding(user: _alice),
      act: (bloc) => bloc.add(const AuthDeleteAccount()),
      expect: () => [
        const AuthDeletingAccount(),
        const AuthDeleteAccountFailed(AuthDeleteAccountFailure.unknown),
        AuthNeedsOnboarding(user: _alice),
      ],
    );
  });
}
