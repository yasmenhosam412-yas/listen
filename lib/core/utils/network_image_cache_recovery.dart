import 'package:cached_network_image/cached_network_image.dart';

/// Recovers from stale disk cache and transient HTTP failures when loading images.
class NetworkImageCacheRecovery {
  /// Number of re-attempts after the first failure (2 => up to 3 loads total).
  static const int maxRetries = 2;

  static bool isStaleDiskCacheError(Object? error) {
    if (error == null) return false;
    final message = error.toString().toLowerCase();
    return message.contains('no such file') ||
        message.contains('pathnotfoundexception') ||
        message.contains('cannot retrieve length of file');
  }

  static bool isPermanentImageError(Object? error) {
    if (error == null) return false;
    final message = error.toString().toLowerCase();
    return message.contains('invalid image') ||
        message.contains('could not instantiate') ||
        message.contains('could not load') ||
        message.contains('failed to decode') ||
        message.contains('decodeexception') ||
        message.contains('unimplemented') ||
        message.contains('invalid statuscode') ||
        message.contains('statuscode: 4') ||
        message.contains('status code 4') ||
        message.contains('404') ||
        message.contains('403') ||
        message.contains('401') ||
        message.contains('410');
  }

  static bool isTransientNetworkError(Object? error) {
    if (error == null || isPermanentImageError(error)) return false;
    final message = error.toString().toLowerCase();
    return message.contains('connection closed') ||
        message.contains('connection reset') ||
        message.contains('connection refused') ||
        message.contains('broken pipe') ||
        message.contains('timed out') ||
        message.contains('timeout') ||
        message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('handshake') ||
        message.contains('network is unreachable');
  }

  static bool isRecoverableError(Object? error) {
    if (isPermanentImageError(error)) return false;
    return isStaleDiskCacheError(error) || isTransientNetworkError(error);
  }

  static bool canRetry(int completedRetries) => completedRetries < maxRetries;

  static Duration retryDelay(int completedRetries) {
    switch (completedRetries) {
      case 0:
        return const Duration(milliseconds: 400);
      case 1:
        return const Duration(milliseconds: 900);
      default:
        return const Duration(milliseconds: 1500);
    }
  }

  static Future<void> evict(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    try {
      await CachedNetworkImage.evictFromCache(trimmed);
    } catch (_) {}
  }

  /// Waits, clears any partial cache entry, then signals the caller to rebuild.
  static Future<void> scheduleRetry({
    required String url,
    required int completedRetries,
    required void Function() onRetry,
  }) async {
    if (!canRetry(completedRetries)) return;
    await Future<void>.delayed(retryDelay(completedRetries));
    try {
      await evict(url);
    } catch (_) {}
    onRetry();
  }
}
