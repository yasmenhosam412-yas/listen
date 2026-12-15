import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/moderation/presentation/content_safety_actions.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_button.dart';

class ChannelDetailsHero extends StatelessWidget {
  const ChannelDetailsHero({
    super.key,
    required this.series,
    required this.topPadding,
  });

  final PodcastSeriesModel series;
  final double topPadding;

  static const double expandedHeight = 220;

  @override
  Widget build(BuildContext context) {
    final imageUrl = series.imageUrl.trim();
    final ownerId = (series.userId ?? series.uuid).trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final showSafety = uid != null && ownerId.isNotEmpty && uid != ownerId;

    return SliverAppBar(
      expandedHeight: expandedHeight + topPadding * 0.25,
      pinned: true,
      stretch: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: HomePageTheme.surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: HomePageTheme.inkPrimary,
      actions: [
        if (showSafety)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: IconButton(
              tooltip: AppTexts.contentSafety,
              onPressed: () => showContentSafetyMenu(
                context: context,
                targetUserId: ownerId,
                podcastId: ownerId,
                displayName: series.name,
              ),
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.more_vert_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: ShowWishlistIconButton(series: series, glass: true),
        ),
      ],
      leading: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.blurBackground,
        ],
        titlePadding: const EdgeInsetsDirectional.only(
          start: 52,
          bottom: 12,
          end: 16,
        ),
        centerTitle: false,
        title: Text(
          series.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16,
            letterSpacing: -0.2,
            shadows: [
              Shadow(
                offset: Offset(0, 1),
                blurRadius: 8,
                color: Colors.black54,
              ),
            ],
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.isNotEmpty)
              LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  if (!w.isFinite || !h.isFinite || w <= 0 || h <= 0) {
                    return const ColoredBox(color: Color(0xFF1A2B3D));
                  }
                  return Image.network(
                    NetworkImageUrlOptimizer.optimize(
                      imageUrl,
                      NetworkImagePreset.player,
                    ),
                    width: w,
                    height: h,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _HeroFallback(),
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const ColoredBox(color: Color(0xFF1A2B3D));
                    },
                  );
                },
              )
            else
              const _HeroFallback(),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.45),
                    Colors.black.withValues(alpha: 0.1),
                    Colors.black.withValues(alpha: 0.75),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(Icons.podcasts_rounded, color: Colors.white38, size: 72),
      ),
    );
  }
}
