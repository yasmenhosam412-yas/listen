import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/network_image_cache_recovery.dart';
import 'package:liste/core/utils/network_image_debug_logger.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';

/// Small, fixed-size network image for home chrome (continue listening, spotlight).
///
/// Applies URL resize hints, downscales disk/memory cache, and recovers when a
/// stale cache file was deleted by the OS.
class CompactCachedImage extends StatefulWidget {
  const CompactCachedImage({
    super.key,
    required this.imageUrl,
    required this.width,
    required this.height,
    this.preset = NetworkImagePreset.mini,
    this.fit = BoxFit.cover,
    this.errorWidget,
  });

  final String imageUrl;
  final double width;
  final double height;
  final NetworkImagePreset preset;
  final BoxFit fit;
  final Widget Function(BuildContext context)? errorWidget;

  @override
  State<CompactCachedImage> createState() => _CompactCachedImageState();
}

class _CompactCachedImageState extends State<CompactCachedImage> {
  int _retryGeneration = 0;
  bool _retryScheduled = false;

  int get _memPx {
    final w = widget.width;
    if (!w.isFinite || w <= 0) return 200;
    return (w * 2).round().clamp(80, 360);
  }

  int get _diskPx {
    final w = widget.width;
    if (!w.isFinite || w <= 0) return 300;
    return (w * 3).round().clamp(120, 480);
  }

  String get _optimizedUrl => NetworkImageUrlOptimizer.optimize(
        widget.imageUrl,
        widget.preset,
      );

  void _scheduleRetry(String url) {
    if (_retryScheduled ||
        !NetworkImageCacheRecovery.canRetry(_retryGeneration)) {
      return;
    }
    _retryScheduled = true;
    final attempt = _retryGeneration;
    NetworkImageCacheRecovery.scheduleRetry(
      url: url,
      completedRetries: attempt,
      onRetry: () {
        if (!mounted) return;
        setState(() {
          _retryGeneration++;
          _retryScheduled = false;
        });
      },
    ).catchError((_) {
      if (mounted) _retryScheduled = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final url = _optimizedUrl;
    if (url.isEmpty) {
      return errorWidget(context);
    }

    return CachedNetworkImage(
      key: ValueKey('compact_$url$_retryGeneration'),
      imageUrl: url,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      memCacheWidth: _memPx,
      memCacheHeight: _memPx,
      maxWidthDiskCache: _diskPx,
      maxHeightDiskCache: _diskPx,
      progressIndicatorBuilder: (context, progressUrl, progress) {
        NetworkImageDebugLogger.onProgress(url: progressUrl, progress: progress);
        return ColoredBox(color: Colors.grey.shade200);
      },
      errorWidget: (context, failedUrl, error) {
        if (NetworkImageCacheRecovery.isRecoverableError(error) &&
            NetworkImageCacheRecovery.canRetry(_retryGeneration)) {
          _scheduleRetry(failedUrl);
          return ColoredBox(color: Colors.grey.shade200);
        }
        return errorWidget(context);
      },
    );
  }

  Widget errorWidget(BuildContext context) {
    return widget.errorWidget?.call(context) ??
        ColoredBox(
          color: Colors.grey.shade200,
          child: const SizedBox.expand(),
        );
  }
}
