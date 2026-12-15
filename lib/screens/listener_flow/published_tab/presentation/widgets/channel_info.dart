import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:liste/core/moderation/presentation/content_safety_actions.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_button.dart';

class ChannelInfo extends StatelessWidget {
  final PodcastSeriesModel series;
  final int? episodeCount;

  const ChannelInfo({super.key, required this.series, this.episodeCount});

  @override
  Widget build(BuildContext context) {
    var totalListeners = 0;
    var totalLikes = 0;
    for (final ep in series.episodes) {
      totalListeners += ep.stats.listenersCount;
      totalLikes += ep.stats.likesCount;
    }

    final episodesCount =
        episodeCount ??
        series.episodes.where((e) => e.isListableEpisode).length;

    final genres = series.genres.where((g) => g.isNotEmpty).toList();
    final description = series.description.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          series.name,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.15,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        if (genres.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            genres.join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary2.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (series.avgRating > 0) ...[
                    const SizedBox(width: 10),
                    _RatingChip(
                      rating: series.avgRating,
                      onTap: () => _showRatingDialog(context),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatChip(
                    icon: Icons.mic_rounded,
                    label: AppTexts.episodesCount(episodesCount),
                  ),
                  _StatChip(
                    icon: Icons.remove_red_eye_outlined,
                    label: '$totalListeners',
                  ),
                  _StatChip(
                    icon: Icons.favorite_border_rounded,
                    label: '$totalLikes',
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  description,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: HomePageTheme.inkPrimary.withValues(alpha: 0.65),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ChannelActionButton(
                      icon: Icons.star_outline_rounded,
                      label: AppTexts.rate,
                      isPrimary: true,
                      fillWidth: true,
                      onTap: () => _showRatingDialog(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: ShowWishlistActionButton(series: series)),
                ],
              ),
              Builder(
                builder: (context) {
                  final ownerId = (series.userId ?? series.uuid).trim();
                  final uid = FirebaseAuth.instance.currentUser?.uid;
                  if (uid == null || ownerId.isEmpty || uid == ownerId) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => showContentSafetyMenu(
                          context: context,
                          targetUserId: ownerId,
                          podcastId: ownerId,
                          displayName: series.name,
                        ),
                        icon: Icon(
                          Icons.flag_outlined,
                          size: 18,
                          color: HomePageTheme.inkMuted,
                        ),
                        label: Text(
                          AppTexts.reportPodcast,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRatingDialog(BuildContext context) {
    var selectedRating = 0.0;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppTexts.rateChannel),
        content: RatingBar.builder(
          initialRating: 0,
          minRating: 1,
          direction: Axis.horizontal,
          allowHalfRating: true,
          itemCount: 5,
          itemPadding: const EdgeInsets.symmetric(horizontal: 4),
          itemBuilder: (context, _) =>
              const Icon(Icons.star_rounded, color: AppColors.amberTwo),
          onRatingUpdate: (rating) => selectedRating = rating,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppTexts.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (selectedRating <= 0) return;
              context.read<PublishBloc>().add(
                StaticsEvent(
                  userId: series.userId ?? series.uuid,
                  uuid: series.uuid,
                  field: 'channel_rate',
                  rate: selectedRating,
                  userID: FirebaseAuth.instance.currentUser?.uid,
                ),
              );
              Navigator.pop(context);
              Toasts.displayToast(AppTexts.ratingSubmitted);
            },
            child: Text(AppTexts.submit),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.primary2),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({required this.rating, required this.onTap});

  final double rating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.canvas,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_rounded,
                color: AppColors.amberTwo,
                size: 18,
              ),
              const SizedBox(width: 4),
              Text(
                rating.toStringAsFixed(1),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelActionButton extends StatelessWidget {
  const _ChannelActionButton({
    required this.icon,
    required this.label,
    required this.isPrimary,
    this.onTap,
    this.fillWidth = true,
  });

  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback? onTap;
  final bool fillWidth;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 13,
      color: isPrimary ? Colors.white : HomePageTheme.inkPrimary,
    );

    return Material(
      color: isPrimary ? AppColors.primary2 : HomePageTheme.canvas,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: fillWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: isPrimary
                ? null
                : Border.all(color: HomePageTheme.hairline),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isPrimary ? Colors.white : HomePageTheme.inkPrimary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: labelStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
