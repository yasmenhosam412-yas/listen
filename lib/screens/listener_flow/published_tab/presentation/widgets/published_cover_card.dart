import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/deferred_grid_cover_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_button.dart';

class PublishedCoverCard extends StatelessWidget {
  const PublishedCoverCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.episodeCount,
    required this.avgRating,
    required this.onTap,
    this.onAllEpisodes,
    this.series,
    this.width = 140,
    this.itemKey,
    this.badge,
    this.margin,
  });

  final String title;
  final String imageUrl;
  final int episodeCount;
  final double avgRating;
  final VoidCallback onTap;
  final VoidCallback? onAllEpisodes;
  final PodcastSeriesModel? series;
  final double width;
  final String? itemKey;
  final String? badge;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final height = width / 0.72;

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: SizedBox(
        width: width,
        height: height,
        child: Material(
          color: Colors.transparent,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: InkWell(
                      onTap: onTap,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _CoverImage(
                            imageUrl: imageUrl,
                            itemKey: itemKey ?? imageUrl,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x1A000000),
                                  Colors.transparent,
                                  Colors.transparent,
                                  Color(0xE6000000),
                                ],
                                stops: [0.0, 0.35, 0.5, 1.0],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: IgnorePointer(
                        child: _GlassPill(
                          child: Text(
                            badge!.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (avgRating > 0 || series != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (avgRating > 0)
                            IgnorePointer(
                              child: _GlassPill(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 12,
                                      color: AppColors.amberTwo,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      avgRating.toStringAsFixed(1),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (series != null) ...[
                            if (avgRating > 0) const SizedBox(height: 6),
                            ShowWishlistMiniButton(series: series!),
                          ],
                        ],
                      ),
                    ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IgnorePointer(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: onAllEpisodes == null
                                  ? IgnorePointer(
                                      child: _GlassPill(
                                        child: Text(
                                          episodeCount > 0
                                              ? AppTexts.episodesCount(
                                                  episodeCount,
                                                )
                                              : AppTexts.noEpsiodesYet,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    )
                                  : GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: onAllEpisodes,
                                      child: _GlassPill(
                                        child: Text(
                                          AppTexts.allEpisodes,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onTap,
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primary2,
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverImage extends StatelessWidget {
  const _CoverImage({
    required this.imageUrl,
    required this.itemKey,
  });

  final String imageUrl;
  final String itemKey;

  static const _placeholder = ColoredBox(
    color: Color(0xFF1A2B3D),
    child: Center(
      child: Icon(
        Icons.podcasts_rounded,
        color: Colors.white38,
        size: 40,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!isHttpImageUrl(imageUrl)) return _placeholder;

    final optimized = NetworkImageUrlOptimizer.optimize(
      imageUrl,
      NetworkImagePreset.thumb,
    );
    final skipDeferral = NetworkImageUrlOptimizer.gridCoverCanSkipDeferral(
      optimized,
    );

    return DeferredGridCoverImage(
      key: ValueKey('pub_cover_$itemKey'),
      itemKey: itemKey,
      imageUrl: optimized,
      isDark: HomePageTheme.isDark,
      skipDeferral: skipDeferral,
      errorFallback: _placeholder,
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: child,
      ),
    );
  }
}
