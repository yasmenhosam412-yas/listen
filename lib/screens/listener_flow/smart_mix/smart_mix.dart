import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';

class _MixItem {
  const _MixItem(this.episode, {this.resumeAt = Duration.zero});

  final EpisodeModel episode;
  final Duration resumeAt;
}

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

  HapticFeedback.selectionClick();

  final favs = context.read<FavBloc>().state.favListEoisodes;
  final profile = context.read<ProfileBloc>().state;
  HomeBloc? home;
  try {
    home = context.read<HomeBloc>();
  } catch (_) {}

  final mix = _buildSmartMix(
    favorites: favs,
    plan: profile.userPlan ?? const [],
    inProgress: profile.userProgressModel ?? const [],
    completed: profile.userCompltedModel ?? const [],
    lastListen: home?.state.lastListenEntity,
    popularSeries: home?.state.popularContentModel?.podcastSeries ?? const [],
    isPremium: PremiumAccess.unlocksNonCore(context),
    minutes: minutes,
    now: DateTime.now(),
  );

  if (mix.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppTexts.premiumSmartMixEmpty)),
    );
    return;
  }

  HapticFeedback.mediumImpact();
  onPlay(
    mix.first.episode,
    mix.first.resumeAt,
    mix.map((item) => item.episode).toList(),
  );
}

/// Builds a radio-style block: resume unfinished audio, then alternate plan,
/// favorites, and discovery so the same show does not stack.
List<_MixItem> _buildSmartMix({
  required List<FavModel> favorites,
  required List<EpisodeModel> plan,
  required List<UserProgressModel> inProgress,
  required List<UserProgressModel> completed,
  LastListenEntity? lastListen,
  List<PodcastSeriesModel> popularSeries = const [],
  required bool isPremium,
  int minutes = 20,
  DateTime? now,
  Random? random,
}) {
  final rnd = random ?? Random();
  final date = now ?? DateTime.now();
  final done = <String>{
    for (final item in completed)
      if (item.uuid.trim().isNotEmpty) item.uuid.trim(),
  };

  final pool = <String, EpisodeModel>{};

  void consider(EpisodeModel episode) {
    if (!_isMixable(episode)) return;
    if (done.contains(episode.uuid.trim())) return;
    pool.putIfAbsent(episode.uuid.trim(), () => episode);
  }

  _MixItem? opener;
  final last = lastListen;
  if (last != null &&
      last.isPlayable &&
      _isMixable(last.episodeModel) &&
      !_isMostlyFinished(last)) {
    opener = _MixItem(last.episodeModel, resumeAt: last.position);
    pool[last.episodeModel.uuid.trim()] = last.episodeModel;
  }

  final progress = [...inProgress]..sort((a, b) {
      final aMs = a.updatedAt?.millisecondsSinceEpoch ?? 0;
      final bMs = b.updatedAt?.millisecondsSinceEpoch ?? 0;
      return bMs.compareTo(aMs);
    });
  final resumeBucket = <EpisodeModel>[];
  for (final item in progress) {
    if (item.uuid.trim().isEmpty || done.contains(item.uuid.trim())) continue;
    if (opener != null && item.uuid.trim() == opener.episode.uuid.trim()) {
      continue;
    }
    final episode = _episodeFromProgress(item);
    if (!_isMixable(episode)) continue;
    consider(episode);
    resumeBucket.add(episode);
    if (resumeBucket.length >= 2) break;
  }

  final planBucket = plan.where(_isMixable).toList()..shuffle(rnd);
  for (final episode in planBucket) {
    consider(episode);
  }

  final favBucket = _favoritePicks(favorites, rnd);
  for (final episode in favBucket) {
    consider(episode);
  }

  final discoverBucket = <EpisodeModel>[];
  final shuffledSeries = [...popularSeries]..shuffle(rnd);
  for (final series in shuffledSeries) {
    final episode = surpriseEpisodeFromSeries(series);
    if (!_isMixable(episode)) continue;
    if (pool.containsKey(episode.uuid.trim())) continue;
    consider(episode);
    discoverBucket.add(episode);
    if (discoverBucket.length >= 6) break;
  }

  final target = _sessionLength(date.hour, minutes, pool.length);
  final buckets = [
    resumeBucket,
    planBucket,
    favBucket..shuffle(rnd),
    discoverBucket,
  ];

  final mix = <_MixItem>[];
  final used = <String>{};
  if (opener != null) {
    mix.add(opener);
    used.add(opener.episode.uuid.trim());
  }

  var guard = 0;
  while (mix.length < target && guard < 64) {
    guard++;
    var added = false;
    for (final bucket in buckets) {
      if (mix.length >= target) break;
      final pick = _nextDiverse(bucket, mix, used);
      if (pick == null) continue;
      mix.add(_MixItem(pick));
      used.add(pick.uuid.trim());
      added = true;
    }
    if (!added) break;
  }

  if (mix.isEmpty) {
    final leftovers = pool.values.toList()..shuffle(rnd);
    for (final episode in leftovers.take(target.clamp(1, 8))) {
      mix.add(_MixItem(episode));
    }
  }

  if (date.hour >= 19 && mix.isNotEmpty) {
    final closer = dailyQuranPick(isPremium: isPremium, now: date).episode;
    if (closer.hasPlayableMedia &&
        !used.contains(closer.uuid.trim())) {
      mix.add(_MixItem(closer));
    }
  }

  return mix;
}

int _sessionLength(int hour, int minutes, int poolSize) {
  final fromMinutes = minutes <= 12 ? 4 : (minutes / 7).round();
  final byTime = hour < 12 ? 5 : (hour < 17 ? 6 : 5);
  return max(3, min(poolSize, max(fromMinutes, byTime))).clamp(3, 8);
}

bool _isMixable(EpisodeModel episode) {
  if (!episode.hasPlayableMedia) return false;
  if (episode.isRssPlaceholder) return false;
  if (isQuranEpisode(episode)) return false;
  if (episode.contentType == ContentType.youtube ||
      episode.contentType == ContentType.video) {
    return false;
  }
  return true;
}

bool _isMostlyFinished(LastListenEntity last) {
  final fraction = last.progressFraction;
  if (fraction == null) return last.position.inMinutes >= 40;
  return fraction >= 0.9;
}

EpisodeModel _episodeFromProgress(UserProgressModel item) {
  return EpisodeModel(
    uuid: item.uuid,
    title: item.title,
    description: '',
    mediaUrl: item.audioUrl,
    imageUrl: item.imageUrl,
  );
}

List<EpisodeModel> _favoritePicks(List<FavModel> favorites, Random rnd) {
  final picks = <EpisodeModel>[];
  final shows = [...favorites]..shuffle(rnd);
  for (final fav in shows) {
    final playable = [
      for (final episode in fav.podcastSeries)
        if (_isMixable(episode)) episode,
    ];
    if (playable.isNotEmpty) {
      picks.add(playable[rnd.nextInt(playable.length)]);
      continue;
    }
    final fallback = EpisodeModel(
      uuid: fav.uuid ?? '',
      title: fav.subtitle ?? '',
      description: fav.description ?? '',
      mediaUrl: fav.audioUrl ?? '',
      imageUrl: fav.imageUrl ?? '',
      source: fav.source,
      userId: fav.seriesId,
      podcastName: fav.podcastName ?? '',
      categoryName: fav.categoryName ?? '',
      contentType:
          (fav.audioUrl?.contains('youtube') == true ||
              fav.audioUrl?.contains('youtu.be') == true)
          ? ContentType.youtube
          : ContentType.audio,
    );
    if (_isMixable(fallback)) picks.add(fallback);
  }
  return picks;
}

EpisodeModel? _nextDiverse(
  List<EpisodeModel> bucket,
  List<_MixItem> mix,
  Set<String> used,
) {
  final recent = <String>{};
  if (mix.isNotEmpty) recent.add(_showKey(mix.last.episode));
  if (mix.length > 1) recent.add(_showKey(mix[mix.length - 2].episode));

  for (final episode in bucket) {
    final id = episode.uuid.trim();
    if (id.isEmpty || used.contains(id)) continue;
    if (recent.contains(_showKey(episode))) continue;
    return episode;
  }
  for (final episode in bucket) {
    final id = episode.uuid.trim();
    if (id.isEmpty || used.contains(id)) continue;
    return episode;
  }
  return null;
}

String _showKey(EpisodeModel episode) {
  final userId = (episode.userId ?? '').trim();
  if (userId.isNotEmpty) return 'id:$userId';
  final podcast = episode.podcastName.trim();
  if (podcast.isNotEmpty) return 'show:${podcast.toLowerCase()}';
  final source = (episode.source ?? '').trim();
  if (source.isNotEmpty) return 'src:${source.toLowerCase()}';
  return 'ep:${episode.uuid}';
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
                if (!PremiumAccess.unlocksNonCore(context))
                  const Icon(Icons.lock_rounded, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
