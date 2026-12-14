import 'package:opfan/core/auth/models/user_model.dart';
import 'package:opfan/core/services/index.dart';

abstract class IAuthService {
  Future<void> init();
  Stream<AuthStatus> get authStatusStream;
  UserModel? get currentUser;
  bool get isAuthenticated;
  Future<bool> isSessionValid();
  Future<bool> refreshToken();
  Future<bool> restoreGoogleSession();
  Future<UserModel?> signInWithGoogle();
  Future<void> signOut();
  Future<UserModel?> checkAuthStatus();
  Future<void> deleteAccount();
  Future<UserModel?> updateProfile({String? displayName, String? photoUrl});
  Future<bool> hasCompleteProfile(String uid);
  Future<void> updateBodyProfile(UserModel updatedProfile);

  /// Emits each profile saved through [updateBodyProfile], so the global auth
  /// state can follow updates made by any feature.
  Stream<UserModel> get profileChanges;

  /// Emits when the server refuses a profile [updateBodyProfile] already
  /// stored locally; the local profile has been put back to the stored one.
  Stream<void> get profileSyncFailures;
  Future<void> clearCache();
  Map<String, dynamic> getServiceStatus();

  /// Ends [profileChanges] and [profileSyncFailures]; the instance is discarded
  /// afterwards, since [initialize] is memoized and never re-subscribes.
  Future<void> dispose();
}
