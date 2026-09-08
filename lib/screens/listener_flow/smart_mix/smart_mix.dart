import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';

Future<void> openSmartMix(
  BuildContext context, {
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay,
  int minutes = 20,
}) async {
  if (!PremiumAccess.guard(context, toast: AppTexts.premiumSmartMixLocked)) {
    return;
  }
  final favs = context.read<FavBloc>().state.favListEoisodes;
  final plan = context.read<ProfileBloc>().state.userPlan ?? const [];
  final queue = <EpisodeModel>[];
  final seen = <String>{};

  void add(EpisodeModel episode) {
    if (episode.uuid.isEmpty || !seen.add(episode.uuid)) return;
    if (isQuranEpisode(episode) || episode.mediaUrl.trim().isEmpty) return;
    queue.add(episode);
  }

  for (final fav in favs) {
    for (final episode in fav.podcastSeries) {
      add(episode);
    }
    add(
      EpisodeModel(
        uuid: fav.uuid ?? '',
        title: fav.subtitle ?? '',
        description: fav.description ?? '',
        mediaUrl: fav.audioUrl ?? '',
        imageUrl: fav.imageUrl ?? '',
        source: fav.source,
        userId: fav.seriesId,
        contentType:
            (fav.audioUrl?.contains('youtube') == true ||
                fav.audioUrl?.contains('youtu.be') == true)
            ? ContentType.youtube
            : ContentType.audio,
      ),
    );
  }
  for (final episode in plan) {
    add(episode);
  }
  if (queue.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppTexts.premiumSmartMixEmpty)),
    );
    return;
  }
  final desired = minutes <= 10 ? 3 : (minutes / 8).ceil();
  final take = desired.clamp(1, queue.length);
  final mix = queue.take(take).toList();
  onPlay(mix.first, Duration.zero, mix);
}

class SmartMixButton extends StatelessWidget {
  const SmartMixButton({super.key, required this.onPlay});

  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => openSmartMix(context, onPlay: onPlay),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.premiumSmartMix,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      Text(
                        AppTexts.premiumSmartMixDetail,
                        style: TextStyle(
                          fontSize: 12,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!PremiumAccess.isPremium(context))
                  const Icon(Icons.lock_rounded, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
