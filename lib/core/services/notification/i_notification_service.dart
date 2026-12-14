abstract class INotificationService {
  String? get fcmToken;

  bool get isInitialized;

  Future<void> initialize();

  Future<void> subscribeToTopic(String topic);

  Future<void> unsubscribeFromTopic(String topic);

  Future<void> saveTokenToFirestore(String userId);

  Future<void> clearToken();

  /// Stops listening to messages and token refreshes; the instance is discarded
  /// afterwards, since [initialize] is memoized and never re-subscribes.
  Future<void> dispose();
}
