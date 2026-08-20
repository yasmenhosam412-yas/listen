import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/network_image_cache_recovery.dart';
import 'package:liste/core/utils/network_image_debug_logger.dart';
import 'package:shimmer/shimmer.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Remembers grid covers that were already shown so recycled list cells can
/// skip deferral/placeholder when the user scrolls back.
class GridCoverLoadRegistry {
  GridCoverLoadRegistry._();

  static final Set<String> _loaded = <String>{};
  static final Set<String> _failed = <String>{};

  static String _key(String itemKey, String imageUrl) =>
      '$itemKey|${imageUrl.hashCode}';

  static bool contains(String itemKey, String imageUrl) =>
      _loaded.contains(_key(itemKey, imageUrl));

  static void mark(String itemKey, String imageUrl) {
    _loaded.add(_key(itemKey, imageUrl));
    _failed.remove(_key(itemKey, imageUrl));
  }

  static bool hasFailed(String itemKey, String imageUrl) =>
      _failed.contains(_key(itemKey, imageUrl));

  static void markFailed(String itemKey, String imageUrl) {
    _failed.add(_key(itemKey, imageUrl));
    _loaded.remove(_key(itemKey, imageUrl));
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
    this.errorFallback,
  });

  final String itemKey;
  final String imageUrl;
  final bool isDark;

  /// When true, load immediately (URL is already resized server-side).
  final bool skipDeferral;

  /// Shown when the cover URL fails to load.
  final Widget? errorFallback;

  @override
  State<DeferredGridCoverImage> createState() => _DeferredGridCoverImageState();
}

class _DeferredGridCoverImageState extends State<DeferredGridCoverImage>
    with AutomaticKeepAliveClientMixin {
  /// Require a meaningful portion of the tile on screen (not a sliver edge).
  static const double _visibleThreshold = 0.32;
  /// Longer settle reduces downloads during slow fling deceleration.
  static const Duration _settleDuration = Duration(milliseconds: 450);
  static const Duration _giveUpAfter = Duration(seconds: 8);

  Timer? _debounce;
  Timer? _giveUp;
  bool _shouldLoad = false;
  bool _gaveUp = false;
  int _retryGeneration = 0;
  bool _retryScheduled = false;

  @override
  bool get wantKeepAlive => _shouldLoad;

  bool get _isWarm =>
      GridCoverLoadRegistry.contains(widget.itemKey, widget.imageUrl);

  bool get _hasFailed =>
      _gaveUp ||
      GridCoverLoadRegistry.hasFailed(widget.itemKey, widget.imageUrl);

  @override
  void initState() {
    _shouldLoad =
        widget.skipDeferral || _isWarm;
    super.initState();
    if (_shouldLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) => updateKeepAlive());
      _armGiveUp();
    }
  }

  @override
  void didUpdateWidget(DeferredGridCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.itemKey != widget.itemKey) {
      _debounce?.cancel();
      _giveUp?.cancel();
      _gaveUp = false;
      _shouldLoad =
          widget.skipDeferral ||
          GridCoverLoadRegistry.contains(widget.itemKey, widget.imageUrl);
      _retryGeneration = 0;
      _retryScheduled = false;
      setState(() {});
      updateKeepAlive();
      if (_shouldLoad) _armGiveUp();
      return;
    }
    if (!oldWidget.skipDeferral && widget.skipDeferral) {
      _debounce?.cancel();
      _shouldLoad = true;
      setState(() {});
      updateKeepAlive();
      _armGiveUp();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _giveUp?.cancel();
    super.dispose();
  }

  void _armGiveUp() {
    _giveUp?.cancel();
    if (_isWarm || _hasFailed) return;
    _giveUp = Timer(_giveUpAfter, () {
      if (!mounted || _isWarm) return;
      GridCoverLoadRegistry.markFailed(widget.itemKey, widget.imageUrl);
      setState(() => _gaveUp = true);
    });
  }

  void _onVisibility(VisibilityInfo info) {
    if (_shouldLoad || widget.skipDeferral || _hasFailed) return;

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
      _armGiveUp();
    });
  }

  Widget _idleTile() {
    return ColoredBox(
      color: widget.isDark ? const Color(0xFF1B2433) : const Color(0xFFEEF3F8),
    );
  }

  Widget _loadingTile() {
    return _CoverLoading(isDark: widget.isDark);
  }

  Widget _errorBody() {
    return widget.errorFallback ?? _errorFallback(widget.isDark);
  }

  void _failPermanently() {
    _giveUp?.cancel();
    GridCoverLoadRegistry.markFailed(widget.itemKey, widget.imageUrl);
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
        _giveUp?.cancel();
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
              return _loadingTile();
            },
      errorWidget: (context, url, error) {
        if (NetworkImageCacheRecovery.isRecoverableError(error) &&
            NetworkImageCacheRecovery.canRetry(_retryGeneration)) {
          _scheduleImageRetry(url);
          return _loadingTile();
        }
        _failPermanently();
        return _errorBody();
      },
    );
  }

  static Widget _errorFallback(bool isDark) {
    return ColoredBox(
      color: isDark ? const Color(0xFF1B2433) : const Color(0xFFEEF3F8),
      child: const Center(child: _DeferredCoverIcon()),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_hasFailed) return _errorBody();
    if (_shouldLoad) return _cachedImage();

    return VisibilityDetector(
      key: Key('deferred_cover_${widget.itemKey}_${widget.imageUrl.hashCode}'),
      onVisibilityChanged: (info) => _onVisibility(info),
      child: _idleTile(),
    );
  }
}

class _CoverLoading extends StatelessWidget {
  const _CoverLoading({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final base = isDark ? const Color(0xFF243044) : const Color(0xFFE2E8F0);
    final highlight = isDark ? const Color(0xFF3A4A63) : const Color(0xFFF8FAFC);

    return Stack(
      fit: StackFit.expand,
      children: [
        Shimmer.fromColors(
          baseColor: base,
          highlightColor: highlight,
          child: ColoredBox(color: base),
        ),
        Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.primary2.withValues(alpha: 0.9),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeferredCoverIcon extends StatelessWidget {
  const _DeferredCoverIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: const BoxDecoration(
        color: AppColors.primary2,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.headphones,
        color: Colors.white,
        size: 32,
      ),
    );
  }
}
