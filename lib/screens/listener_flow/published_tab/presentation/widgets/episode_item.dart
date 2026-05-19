import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bool isVideo =
        ep.contentType == ContentType.video ||
        ep.contentType == ContentType.youtube;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(18),
                child: _EpisodeThumbnail(ep: ep, isVideo: isVideo),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _EpisodeHeader(ep: ep),
                            const SizedBox(height: 6),
                            _EpisodeDescription(description: ep.description),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _EpisodeInteractions(
                      ep: ep,
                      onLike: onLike,
                      onComment: onComment,
                      onTap: onTap,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EpisodeThumbnail extends StatelessWidget {
  final EpisodeModel ep;
  final bool isVideo;

  const _EpisodeThumbnail({required this.ep, required this.isVideo});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isYoutube = ep.contentType == ContentType.youtube;

    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: CachedNetworkImage(
            imageUrl: NetworkImageUrlOptimizer.optimize(
              ep.imageUrl,
              NetworkImagePreset.thumb,
            ),
            width: 100,
            height: 100,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: isDark ? Colors.grey[900] : Colors.grey[200],
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            errorWidget: (context, url, error) => const Icon(Icons.error),
          ),
        ),
        if (isVideo)
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              isYoutube
                  ? Icons.play_circle_filled
                  : Icons.play_circle_fill_rounded,
              color: isYoutube ? Colors.red : Colors.white,
              size: 40,
            ),
          )
        else
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade900 : Colors.white,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 4),
                ],
              ),
              child: Icon(
                ep.contentType == ContentType.rss
                    ? Icons.rss_feed_rounded
                    : Icons.mic_rounded,
                color: AppColors.primary2,
                size: 16,
              ),
            ),
          ),
      ],
    );
  }
}

class _EpisodeHeader extends StatelessWidget {
  final EpisodeModel ep;
  const _EpisodeHeader({required this.ep});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Text(
            ep.title,
            style:
                (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                    .copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: -0.3,
                    ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        _TypeBadge(type: ep.contentType),
      ],
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final ContentType type;
  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    Color color = Colors.orange;
    String label = "AUDIO";
    if (type == ContentType.video) {
      color = Colors.blue;
      label = "VIDEO";
    } else if (type == ContentType.youtube) {
      color = Colors.red;
      label = "YOUTUBE";
    } else if (type == ContentType.rss) {
      color = Colors.green;
      label = "RSS";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _EpisodeDescription extends StatelessWidget {
  final String description;
  const _EpisodeDescription({required this.description});

  static final RegExp _htmlExp = RegExp(
    r"<[^>]*>",
    multiLine: true,
    caseSensitive: true,
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanText = description.replaceAll(_htmlExp, '').trim();

    return Text(
      cleanText,
      style: TextStyle(
        color: isDark ? Colors.white70 : Colors.grey.shade600,
        fontSize: 13,
        height: 1.3,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Like / comment / view chips read [EpisodeModel.isLiked], [EpisodeModel.stats], etc.
/// The published channel details screen reapplies an in-memory cache when you reopen
/// it so counts and filled icons stay in sync after likes, views, and reviews.
class _EpisodeInteractions extends StatelessWidget {
  final EpisodeModel ep;
  final Function(EpisodeModel) onLike;
  final Function(EpisodeModel) onComment;
  final VoidCallback onTap;

  const _EpisodeInteractions({
    required this.ep,
    required this.onLike,
    required this.onComment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final stats = ep.stats;

    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ActionLink(
                icon:
                    ep.isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                color: ep.isLiked ? Colors.red : Colors.grey.shade400,
                label: stats.likesCount.toString(),
                onTap: () => onLike(ep),
              ),
              _ActionLink(
                icon:
                    (ep.isCommented || ep.isReviewed)
                        ? Icons.chat_bubble_rounded
                        : Icons.chat_bubble_outline_rounded,
                color:
                    (ep.isCommented || ep.isReviewed)
                        ? Colors.blue
                        : Colors.grey.shade400,
                label: stats.commentsCount.toString(),
                onTap: () => onComment(ep),
              ),
              _ActionLink(
                icon:
                    ep.isViewed
                        ? Icons.remove_red_eye_rounded
                        : Icons.remove_red_eye_outlined,
                color: ep.isViewed ? Colors.blue : Colors.grey.shade400,
                label: stats.listenersCount.toString(),
                onTap: onTap,
              ),
              _RatingInfo(count: stats.reviewsCount),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _BookmarkButton(episodeId: ep.uuid, ep: ep),
      ],
    );
  }
}

class _RatingInfo extends StatelessWidget {
  final int count;
  const _RatingInfo({required this.count});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
        const SizedBox(width: 4),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white70 : Colors.grey.shade600,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _ActionLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionLink({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color ?? Colors.grey.shade400),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white70 : Colors.grey.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  final String episodeId;
  final EpisodeModel ep;

  const _BookmarkButton({required this.episodeId, required this.ep});

  @override
  Widget build(BuildContext context) {
    // Optimization: Use context.select to only rebuild if THIS specific ID's fav status changes
    final isFaved = context.select<FavBloc, bool>(
      (bloc) => bloc.state.favListUUIDS.contains(episodeId),
    );

    return IconButton(
      constraints: const BoxConstraints(),
      padding: EdgeInsets.zero,
      onPressed: () {
        context.read<FavBloc>().add(
          ToggleFavEvent(episode: ep, podcastSerisec: const []),
        );
      },
      icon: Icon(
        isFaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: isFaved ? AppColors.primary2 : Colors.grey.shade400,
        size: 24,
      ),
    );
  }
}
