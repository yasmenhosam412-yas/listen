import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/network_image_debug_logger.dart';
import 'package:visibility_detector/visibility_detector.dart';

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

class _DeferredGridCoverImageState extends State<DeferredGridCoverImage> {
  /// Require a meaningful portion of the tile on screen (not a sliver edge).
  static const double _visibleThreshold = 0.22;
  /// Longer settle reduces downloads during slow fling deceleration.
  static const Duration _settleDuration = Duration(milliseconds: 380);

  Timer? _debounce;
  late bool _shouldLoad;

  @override
  void initState() {
    super.initState();
    _shouldLoad = widget.skipDeferral;
  }

  @override
  void didUpdateWidget(DeferredGridCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl || oldWidget.itemKey != widget.itemKey) {
      _debounce?.cancel();
      _shouldLoad = widget.skipDeferral;
      setState(() {});
      return;
    }
    if (!oldWidget.skipDeferral && widget.skipDeferral) {
      _debounce?.cancel();
      _shouldLoad = true;
      setState(() {});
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
    });
  }

  Widget _placeholder() {
    return ColoredBox(
      color: widget.isDark ? Colors.grey.shade900 : Colors.grey.shade200,
      child: const SizedBox.expand(),
    );
  }

  Widget _cachedImage() {
    return CachedNetworkImage(
      imageUrl: widget.imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      memCacheHeight: 180,
      memCacheWidth: 180,
      maxHeightDiskCache: 360,
      maxWidthDiskCache: 360,
      progressIndicatorBuilder: (context, url, progress) {
        NetworkImageDebugLogger.onProgress(url: url, progress: progress);
        return _placeholder();
      },
      errorWidget: (context, url, error) => _errorFallback(widget.isDark),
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
