import 'package:liste/core/services/notification_service.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';

/// Keeps FCM `talker_{uid}` topics in sync with [FollowingStore].
abstract final class FollowingTopicSync {
  static bool isFollowablePublisher(String? userId) {
    final id = (userId ?? '').trim();
    return id.isNotEmpty;
  }

  static Future<void> onFollowed(String publisherUserId) async {
    final id = publisherUserId.trim();
    if (id.isEmpty) return;
    try {
      await NotificationService().subscribeToTalker(id);
    } catch (_) {}
  }

  static Future<void> onUnfollowed(String publisherUserId) async {
    final id = publisherUserId.trim();
    if (id.isEmpty) return;
    try {
      await NotificationService().unsubscribeFromTalker(id);
    } catch (_) {}
  }

  static Future<void> syncFromFollowing(List<ShowWishlistItem> items) async {
    for (final item in items) {
      final uid = item.userId.trim();
      if (!isFollowablePublisher(uid)) continue;
      await onFollowed(uid);
    }
  }
}
