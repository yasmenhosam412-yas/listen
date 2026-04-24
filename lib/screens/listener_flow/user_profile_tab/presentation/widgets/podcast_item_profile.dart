import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:lottie/lottie.dart';
import '../../../../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';

class PodcastItemProfile extends StatefulWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> allEpisodes;
  final Function(EpisodeModel podcast) onSelected;
  final EpisodeModel? podcastSelected;
  final List<String> favUUIDS;

  const PodcastItemProfile({
    super.key,
    required this.podcast,
    required this.allEpisodes,
    required this.onSelected,
    required this.podcastSelected,
    required this.favUUIDS,
  });

  @override
  State<PodcastItemProfile> createState() => _PodcastItemProfileState();
}

class _PodcastItemProfileState extends State<PodcastItemProfile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    if (isSelected(widget.podcast)) _controller.forward();
  }

  bool isSelected(EpisodeModel episode) =>
      widget.podcastSelected?.uuid == episode.uuid;

  @override
  void didUpdateWidget(covariant PodcastItemProfile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (isSelected(widget.podcast) &&
        oldWidget.podcastSelected?.uuid != widget.podcast.uuid) {
      _controller.forward(from: 0.0);
    } else if (!isSelected(widget.podcast) &&
        oldWidget.podcastSelected?.uuid == widget.podcast.uuid) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFav = widget.favUUIDS.contains(widget.podcast.uuid);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        widget.onSelected(widget.podcast);
      },
      onDoubleTap: () {
        context.read<FavBloc>().add(
          ToggleFavEvent(
            episode: widget.podcast,
            podcastSerisec: widget.allEpisodes,
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isSelected(widget.podcast) 
              ? (isDark ? Colors.green.withValues(alpha: 0.2) : Colors.green[50]) 
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: isSelected(widget.podcast)
              ? Border.all(color: AppColors.primary, width: 3)
              : (isDark ? Border.all(color: theme.dividerColor) : null),
          boxShadow: [
            BoxShadow(
              color: (isSelected(widget.podcast) ? AppColors.primary : Colors.black)
                  .withValues(alpha: isDark ? 0.3 : 0.15),
              blurRadius: isSelected(widget.podcast) ? 12 : 6,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(14),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: widget.podcast.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      placeholder: (context, url) =>
                          Center(child: Lottie.asset(AppImages.loading)),
                      errorWidget: (context, url, error) => Container(
                        color: isDark ? Colors.grey.shade800 : Colors.grey[300],
                        child: const Icon(
                          Icons.broken_image,
                          size: 40,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.allEpisodes.isNotEmpty)
                  InkWell(
                    onTap: () => _showEpisodesDialog(context),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppTexts.allEpisodes,
                            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary2,
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: AppColors.primary2,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Positioned(
              top: 8,
              right: 8,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: isSelected(widget.podcast)
                    ? const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 28,
                )
                    : const SizedBox.shrink(),
              ),
            ),
            if (isFav)
              const Positioned(
                top: 8,
                left: 8,
                child: Icon(
                  Icons.favorite,
                  color: Colors.redAccent,
                  size: 24,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showEpisodesDialog(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppTexts.allEpisodes2,
                        style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Container(height: 1, color: theme.dividerColor),
                SizedBox(
                  width: double.maxFinite,
                  height: 380,
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.allEpisodes.length,
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.82,
                    ),
                    itemBuilder: (context, index) {
                      final episode = widget.allEpisodes[index];
                      final hasTitle = episode.title.trim().isNotEmpty;
                      final selected = isSelected(episode);

                      return GestureDetector(
                        onTap: () {
                          widget.onSelected(episode);
                          Navigator.pop(context);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.grey.shade900 : Colors.grey[100],
                            borderRadius: BorderRadius.circular(18),
                            border: selected
                                ? Border.all(
                                color: Colors.greenAccent, width: 3)
                                : (isDark ? Border.all(color: theme.dividerColor) : null),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 6,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: hasTitle ? 7 : 10,
                                  child: CachedNetworkImage(
                                    imageUrl: episode.imageUrl,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorWidget: (context, url, error) =>
                                    const Icon(Icons.broken_image,
                                        size: 40),
                                    placeholder: (context, url) => Center(
                                        child: Lottie.asset(AppImages.loading)),
                                  ),
                                ),
                                if (hasTitle)
                                  Expanded(
                                    flex: 3,
                                    child: Container(
                                      color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 6),
                                      child: Text(
                                        episode.title,
                                        style:
                                        (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16, top: 8),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 12),
                      elevation: 4,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      AppTexts.close,
                      style: AppTextStyles.font14Black.copyWith(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
