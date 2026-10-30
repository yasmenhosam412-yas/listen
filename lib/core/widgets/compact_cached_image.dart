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
    this.constrain = true,
    this.errorWidget,
  });

  final String imageUrl;
  final double width;
  final double height;
  final NetworkImagePreset preset;
  final BoxFit fit;

  /// When false, the original URL is loaded with no resize or decode cap.
  final bool constrain;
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

  String get _optimizedUrl {
    final raw = widget.imageUrl.trim();
    if (!widget.constrain) return raw;
    return NetworkImageUrlOptimizer.optimize(raw, widget.preset);
  }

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
      memCacheWidth: widget.constrain ? _memPx : null,
      memCacheHeight: widget.constrain ? _memPx : null,
      maxWidthDiskCache: widget.constrain ? _diskPx : null,
      maxHeightDiskCache: widget.constrain ? _diskPx : null,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      progressIndicatorBuilder: (context, progressUrl, progress) {
        NetworkImageDebugLogger.onProgress(url: progressUrl, progress: progress);
        return errorWidget(context);
      },
      errorWidget: (context, failedUrl, error) {
        if (NetworkImageCacheRecovery.isRecoverableError(error) &&
            NetworkImageCacheRecovery.canRetry(_retryGeneration)) {
          _scheduleRetry(failedUrl);
        }
        return errorWidget(context);
      },
    );
  }

  Widget errorWidget(BuildContext context) {
    return widget.errorWidget?.call(context) ??
        CoverPlaceholder(iconSize: widget.width.isFinite ? widget.width * 0.42 : 22);
  }
}

/// Shown when a cover URL is empty or the download/decode fails.
class CoverPlaceholder extends StatelessWidget {
  const CoverPlaceholder({super.key, this.iconSize = 22});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xFF221E1A) : const Color(0xFFEDE6DA),
      child: Center(
        child: Icon(
          Icons.podcasts_rounded,
          color: const Color(0xFFC45C26),
          size: iconSize.clamp(16, 36),
        ),
      ),
    );
  }
}
