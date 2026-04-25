import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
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

  String _stripHtmlTags(String htmlText) {
    RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlText.replaceAll(exp, '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    bool isVideo =
        ep.contentType == ContentType.video ||
        ep.contentType == ContentType.youtube;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _buildThumbnail(context, isVideo),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ep.title,
                              style:
                                  (isDark
                                          ? AppTextStyles.font14White
                                          : AppTextStyles.font16Black)
                                      .copyWith(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        letterSpacing: -0.3,
                                      ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _buildTypeBadge(),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _stripHtmlTags(ep.description),
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.grey.shade600,
                          fontSize: 13,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 14),
                      _buildInteractions(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail(BuildContext context, bool isVideo) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    bool isYoutube = ep.contentType == ContentType.youtube;
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            image: DecorationImage(
              image: CachedNetworkImageProvider(ep.imageUrl),
              fit: BoxFit.cover,
            ),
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

  Widget _buildTypeBadge() {
    Color color = Colors.orange;
    String label = "AUDIO";
    if (ep.contentType == ContentType.video) {
      color = Colors.blue;
      label = "VIDEO";
    } else if (ep.contentType == ContentType.youtube) {
      color = Colors.red;
      label = "YOUTUBE";
    } else if (ep.contentType == ContentType.rss) {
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

  Widget _buildInteractions(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    bool isLiked = ep.isLiked;
    bool isCommented = ep.isCommented || ep.isReviewed;
    bool isViewed = ep.isViewed;

    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ActionLink(
                icon: isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: isLiked ? Colors.red : Colors.grey.shade400,
                label: ep.stats.likesCount.toString(),
                onTap: () => onLike(ep),
              ),
              _ActionLink(
                icon: isCommented
                    ? Icons.chat_bubble_rounded
                    : Icons.chat_bubble_outline_rounded,
                color: isCommented ? Colors.blue : Colors.grey.shade400,
                label: ep.stats.commentsCount.toString(),
                onTap: () => onComment(ep),
              ),
              _ActionLink(
                icon: isViewed
                    ? Icons.remove_red_eye_rounded
                    : Icons.remove_red_eye_outlined,
                color: isViewed ? Colors.blue : Colors.grey.shade400,
                label: ep.stats.listenersCount.toString(),
                onTap: onTap,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    ep.stats.reviewsCount.toString(),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _BookmarkButton(ep: ep, allEpisodes: allEpisodes),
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
  final EpisodeModel ep;
  final List<EpisodeModel> allEpisodes;

  const _BookmarkButton({required this.ep, required this.allEpisodes});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavBloc, FavState>(
      builder: (context, state) {
        bool isFaved = state.favListUUIDS.contains(ep.uuid);
        return IconButton(
          constraints: const BoxConstraints(),
          padding: EdgeInsets.zero,
          onPressed: () {
            context.read<FavBloc>().add(
              ToggleFavEvent(episode: ep, podcastSerisec: []),
            );
          },
          icon: Icon(
            isFaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            color: isFaved ? AppColors.primary2 : Colors.grey.shade400,
            size: 24,
          ),
        );
      },
    );
  }
}
