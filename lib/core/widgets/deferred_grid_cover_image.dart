import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/network_image_cache_recovery.dart';
import 'package:liste/core/utils/network_image_debug_logger.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Remembers grid covers that were already shown so recycled list cells can
/// skip deferral/placeholder when the user scrolls back.
class GridCoverLoadRegistry {
  GridCoverLoadRegistry._();

  static final Set<String> _loaded = <String>{};

  static String _key(String itemKey, String imageUrl) =>
      '$itemKey|${imageUrl.hashCode}';

  static bool contains(String itemKey, String imageUrl) =>
      _loaded.contains(_key(itemKey, imageUrl));

  static void mark(String itemKey, String imageUrl) {
    _loaded.add(_key(itemKey, imageUrl));
  }
}

/// Grid artwork that avoids starting a network download until the cell is
/// meaningfully visible and the scroll position has settled briefly.
///
/// [CachedNetworkImage] still fetches full bytes for many CDNs; deferring
/// avoids burning bandwidth on rows the user flings past.
class DeferredGridCoverImage extends StatefulWidget {
  const DeferredGridCoverImage({
    super.key,
    required this.itemKey,
    required this.imageUrl,
    required this.isDark,
    this.skipDeferral = false,
  });

  final String itemKey;
  final String imageUrl;
  final bool isDark;

  /// When true, load immediately (URL is already resized server-side).
  final bool skipDeferral;

  @override
  State<DeferredGridCoverImage> createState() => _DeferredGridCoverImageState();
}

class _DeferredGridCoverImageState extends State<DeferredGridCoverImage>
    with AutomaticKeepAliveClientMixin {
  /// Require a meaningful portion of the tile on screen (not a sliver edge).
  static const double _visibleThreshold = 0.32;
  /// Longer settle reduces downloads during slow fling deceleration.
  static const Duration _settleDuration = Duration(milliseconds: 450);

  Timer? _debounce;
  bool _shouldLoad = false;
  int _retryGeneration = 0;
  bool _retryScheduled = false;

  @override
  bool get wantKeepAlive => _shouldLoad;

  bool get _isWarm =>
      GridCoverLoadRegistry.contains(widget.itemKey, widget.imageUrl);

  @override
  void initState() {
    _shouldLoad =
        widget.skipDeferral || _isWarm;
    super.initState();
    if (_shouldLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) => updateKeepAlive());
    }
  }

  @override
  void didUpdateWidget(DeferredGridCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.itemKey != widget.itemKey) {
      _debounce?.cancel();
      _shouldLoad =
          widget.skipDeferral ||
          GridCoverLoadRegistry.contains(widget.itemKey, widget.imageUrl);
      _retryGeneration = 0;
      _retryScheduled = false;
      setState(() {});
      updateKeepAlive();
      return;
    }
    if (!oldWidget.skipDeferral && widget.skipDeferral) {
      _debounce?.cancel();
      _shouldLoad = true;
      setState(() {});
      updateKeepAlive();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onVisibility(VisibilityInfo info) {
    if (_shouldLoad || widget.skipDeferral) return;

    if (info.visibleFraction < _visibleThreshold) {
      _debounce?.cancel();
      _debounce = null;
      return;
    }

    _debounce?.cancel();
    _debounce = Timer(_settleDuration, () {
      if (!mounted || _shouldLoad) return;
      setState(() => _shouldLoad = true);
      updateKeepAlive();
    });
  }

  Widget _placeholder() {
    return ColoredBox(
      color: widget.isDark ? Colors.grey.shade900 : Colors.grey.shade200,
      child: const SizedBox.expand(),
    );
  }

  void _scheduleImageRetry(String url) {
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

  Widget _cachedImage() {
    final warm = _isWarm;
    return CachedNetworkImage(
      key: ValueKey(
        'deferred_${widget.itemKey}_${widget.imageUrl.hashCode}_$_retryGeneration',
      ),
      imageUrl: widget.imageUrl,
      cacheKey: widget.imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      fadeInDuration: warm ? Duration.zero : const Duration(milliseconds: 200),
      fadeOutDuration: Duration.zero,
      memCacheHeight: 180,
      memCacheWidth: 180,
      maxHeightDiskCache: 360,
      maxWidthDiskCache: 360,
      imageBuilder: (context, imageProvider) {
        GridCoverLoadRegistry.mark(widget.itemKey, widget.imageUrl);
        return Image(
          image: imageProvider,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
        );
      },
      progressIndicatorBuilder: warm
          ? null
          : (context, url, progress) {
              NetworkImageDebugLogger.onProgress(url: url, progress: progress);
              if (progress.progress == 1.0) {
                GridCoverLoadRegistry.mark(widget.itemKey, widget.imageUrl);
              }
              return _placeholder();
            },
      errorWidget: (context, url, error) {
        if (NetworkImageCacheRecovery.isRecoverableError(error) &&
            NetworkImageCacheRecovery.canRetry(_retryGeneration)) {
          _scheduleImageRetry(url);
          return _placeholder();
        }
        return _errorFallback(widget.isDark);
      },
    );
  }

  static Widget _errorFallback(bool isDark) {
    return ColoredBox(
      color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
      child: Center(child: Image.asset(AppImages.noImage, width: 40)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_shouldLoad) {
      return _cachedImage();
    }

    return VisibilityDetector(
      key: Key('deferred_cover_${widget.itemKey}_${widget.imageUrl.hashCode}'),
      onVisibilityChanged: (info) => _onVisibility(info),
      child: _placeholder(),
    );
  }
}
