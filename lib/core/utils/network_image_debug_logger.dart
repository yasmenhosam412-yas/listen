import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';

/// Debug-only helper to estimate network image download size.
class NetworkImageDebugLogger {
  static const bool enabled = true;

  static int _totalImageBytes = 0;
  static final Set<String> _countedUrls = <String>{};

  static void onProgress({
    required String url,
    required DownloadProgress progress,
  }) {
    if (!kDebugMode || !enabled) return;

    final totalSize = progress.totalSize;
    if (totalSize == null || totalSize <= 0) return;

    // Count each unique URL once so retries/rebuilds do not inflate totals.
    if (_countedUrls.add(url)) {
      _totalImageBytes += totalSize;
      debugPrint(
        '[IMG] $url | size=${_kb(totalSize)}KB | totalImages=${_kb(_totalImageBytes)}KB',
      );
    }
  }

  static String _kb(int bytes) => (bytes / 1024).toStringAsFixed(1);
}
