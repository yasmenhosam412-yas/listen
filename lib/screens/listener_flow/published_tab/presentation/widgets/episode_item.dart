import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_download_button.dart';
import 'package:liste/screens/listener_flow/suggest_episode.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class EpisodeItem extends StatelessWidget {
  final EpisodeModel ep;
  final List<EpisodeModel> allEpisodes;
  final VoidCallback onTap;
  final Function(EpisodeModel) onLike;
  final Function(EpisodeModel) onComment;
  final Function(EpisodeModel)? onMiniPlayer;
  final Function(EpisodeModel)? onYoutubeLink;

  const EpisodeItem({
    super.key,
    required this.ep,
    required this.allEpisodes,
    required this.onTap,
    required this.onLike,
    required this.onComment,
    this.onMiniPlayer,
    this.onYoutubeLink,
  });

  static final RegExp _htmlExp = RegExp(r'<[^>]*>');

  @override
  Widget build(BuildContext context) {
    final isVideo =
        ep.contentType == ContentType.video ||
        ep.contentType == ContentType.youtube;
    final cleanDesc = ep.description.replaceAll(_htmlExp, '').trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: HomePageTheme.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _EpisodeThumb(ep: ep, isVideo: isVideo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    ep.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      height: 1.25,
                                      color: HomePageTheme.inkPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _TypeBadge(type: ep.contentType),
                              ],
                            ),
                            if (cleanDesc.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                cleanDesc,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.3,
                                  color: HomePageTheme.inkPrimary.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                              ),
                            ],
                            if (ep.categoryName.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary2.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    ep.categoryName.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _PlayChip(isVideo: isVideo),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _EpisodeInteractions(
                    ep: ep,
                    onLike: onLike,
                    onComment: onComment,
                    onTap: onTap,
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

class _EpisodeThumb extends StatelessWidget {
  const _EpisodeThumb({required this.ep, required this.isVideo});

  final EpisodeModel ep;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    final isYoutube = ep.contentType == ContentType.youtube;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ep.imageUrl.trim().isNotEmpty)
              CompactCachedImage(
                imageUrl: ep.imageUrl,
                width: 56,
                height: 56,
                preset: NetworkImagePreset.mini,
                fit: BoxFit.cover,
                errorWidget: (_) => const _ThumbFallback(),
              )
            else
              const _ThumbFallback(),
            if (isVideo)
              ColoredBox(
                color: Colors.black.withValues(alpha: 0.35),
                child: Icon(
                  isYoutube
                      ? Icons.play_circle_outline_rounded
                      : Icons.play_arrow_rounded,
                  color: isYoutube ? Colors.red.shade400 : Colors.white,
                  size: 28,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFE8EEF5),
      child: Icon(Icons.podcasts_rounded, color: AppColors.primary2, size: 24),
    );
  }
}

class _PlayChip extends StatelessWidget {
  const _PlayChip({required this.isVideo});

  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isVideo
              ? [Colors.red.shade600, Colors.red.shade800]
              : const [AppColors.primary, AppColors.primary2],
        ),
        shape: BoxShape.circle,
      ),
      child: Icon(
        isVideo ? Icons.play_circle_outline_rounded : Icons.play_arrow_rounded,
        color: Colors.white,
        size: 22,
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});

  final ContentType type;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (type) {
      ContentType.video => (Colors.blue, 'VIDEO'),
      ContentType.youtube => (Colors.red, 'YT'),
      ContentType.rss => (Colors.green, 'RSS'),
      _ => (AppColors.primary2, 'AUDIO'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _EpisodeInteractions extends StatelessWidget {
  const _EpisodeInteractions({
    required this.ep,
    required this.onLike,
    required this.onComment,
    required this.onTap,
  });

  final EpisodeModel ep;
  final Function(EpisodeModel) onLike;
  final Function(EpisodeModel) onComment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stats = ep.stats;

    return Row(
      children: [
        _InteractionChip(
          icon: ep.isLiked
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          label: '${stats.likesCount}',
          color: ep.isLiked ? AppColors.redBlood : null,
          onTap: () => onLike(ep),
        ),
        const SizedBox(width: 8),
        _InteractionChip(
          icon: (ep.isCommented || ep.isReviewed)
              ? Icons.chat_bubble_rounded
              : Icons.chat_bubble_outline_rounded,
          label: '${stats.commentsCount}',
          color: (ep.isCommented || ep.isReviewed) ? AppColors.primary2 : null,
          onTap: () => onComment(ep),
        ),
        const SizedBox(width: 8),
        _InteractionChip(
          icon: ep.isViewed
              ? Icons.remove_red_eye_rounded
              : Icons.remove_red_eye_outlined,
          label: '${stats.listenersCount}',
          color: ep.isViewed ? AppColors.primary2 : null,
          onTap: onTap,
        ),
        const SizedBox(width: 8),
        _InteractionChip(
          icon: Icons.star_rounded,
          label: '${stats.reviewsCount}',
          color: AppColors.amberTwo,
          onTap: onTap,
        ),
        const Spacer(),
        IconButton(
          tooltip: AppTexts.suggestToEveryone,
          visualDensity: VisualDensity.compact,
          onPressed: () => suggestEpisodeToEveryone(context, ep),
          icon: const Icon(
            Icons.campaign_outlined,
            size: 20,
            color: AppColors.primary2,
          ),
        ),
        OfflineDownloadButton(episode: ep),
        _BookmarkButton(episodeId: ep.uuid, ep: ep),
      ],
    );
  }
}

class _InteractionChip extends StatelessWidget {
  const _InteractionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? HomePageTheme.inkPrimary.withValues(alpha: 0.45);

    return Material(
      color: HomePageTheme.canvas,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: tint),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: tint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  const _BookmarkButton({required this.episodeId, required this.ep});

  final String episodeId;
  final EpisodeModel ep;

  @override
  Widget build(BuildContext context) {
    final isFaved = context.select<FavBloc, bool>(
      (bloc) => bloc.state.favListUUIDS.contains(episodeId),
    );

    return Material(
      color: HomePageTheme.canvas,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          context.read<FavBloc>().add(
            ToggleFavEvent(episode: ep, podcastSerisec: const []),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            isFaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            color: isFaved ? AppColors.primary2 : Colors.grey.shade400,
            size: 20,
          ),
        ),
      ),
    );
  }
}
