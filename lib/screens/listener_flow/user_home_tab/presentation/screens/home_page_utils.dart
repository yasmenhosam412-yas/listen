import 'dart:math';

import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';

const int homePopularPageSize = 12;

List<Genre> selectedGenresFromFavorites(List<String> favedCats) {
  if (favedCats.isEmpty) {
    return const [
      Genre.PODCASTSERIES_ARTS,
      Genre.PODCASTSERIES_BUSINESS,
      Genre.PODCASTSERIES_COMEDY,
      Genre.PODCASTSERIES_EDUCATION,
      Genre.PODCASTSERIES_SOCIETY_AND_CULTURE,
      Genre.PODCASTSERIES_TECHNOLOGY,
      Genre.PODCASTSERIES_NEWS,
      Genre.PODCASTSERIES_SCIENCE,
    ];
  }

  final selected = <Genre>[];
  for (final catName in favedCats) {
    final category = resolveListeningCategory(catName);
    if (category != null) {
      selected.addAll(category.genres);
    }
  }
  return selected.isEmpty ? Genre.values : selected.toSet().toList();
}

/// Genres for the home feed: a single category, or the favourites mix.
List<Genre> homeFeedGenres({
  required ListeningCategory? selectedCategory,
  required List<String> favedCats,
}) {
  if (selectedCategory != null) {
    return selectedCategory.genres;
  }
  return selectedGenresFromFavorites(favedCats);
}

EpisodeModel? resolvePlayableEpisode(
  EpisodeModel preferred,
  List<EpisodeModel> episodes,
) {
  if (preferred.hasPlayableMedia) return preferred;
  for (final e in episodes) {
    if (e.hasPlayableMedia) return e;
  }
  return null;
}

List<EpisodeModel> orderedPlayableQueue(
  EpisodeModel selected,
  List<EpisodeModel> episodes,
) {
  final playable = episodes.where((e) => e.hasPlayableMedia).toList();
  if (playable.isEmpty) return const [];
  final i = playable.indexWhere((e) => e.uuid == selected.uuid);
  if (i <= 0) return playable;
  return [...playable.sublist(i), ...playable.sublist(0, i)];
}

PodcastSeriesModel? dailySpotlightSeries(List<PodcastSeriesModel> list) {
  final playable = list
      .where((s) => s.episodes.any((e) => e.hasPlayableMedia))
      .toList();
  if (playable.isEmpty) return null;
  final d = DateTime.now();
  final seed = d.year * 10000 + d.month * 100 + d.day;
  final rnd = Random(seed);
  return playable[rnd.nextInt(playable.length)];
}

String plainEpisodeTitle(String raw) =>
    raw.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ').trim();

String timeBasedGreeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return AppTexts.homeGreetingMorning;
  if (hour < 17) return AppTexts.homeGreetingAfternoon;
  return AppTexts.homeGreetingEvening;
}

bool looksLikeNetworkIssue(String? message) {
  if (message == null || message.trim().isEmpty) return true;
  final m = message.toLowerCase();
  return m.contains('internet') ||
      m.contains('network') ||
      m.contains('timeout') ||
      m.contains('connection') ||
      m.contains('socket') ||
      m.contains('host lookup') ||
      m.contains('failed host') ||
      m.contains('timed out');
}

String messageForPopularFirstLoadFailure(HomeState state) {
  if (looksLikeNetworkIssue(state.error)) return AppTexts.noInternet;
  return state.error?.trim().isNotEmpty == true
      ? state.error!.trim()
      : AppTexts.problemLoadingPodcast;
}

String messageForPopularPaginationFailure(HomeState state) {
  if (looksLikeNetworkIssue(state.error)) return AppTexts.noInternet;
  return AppTexts.failedLoadMorePodcasts;
}

EpisodeModel representativeEpisodeForSeries(PodcastSeriesModel series) {
  final first =
      series.episodes.isNotEmpty ? series.episodes.first : null;
  return EpisodeModel(
    // Prefer the real episode uuid — series uuid cannot be played/fetched as audio.
    uuid: (first != null && first.uuid.trim().isNotEmpty)
        ? first.uuid
        : series.uuid,
    title: series.name,
    description: series.description,
    mediaUrl: first?.mediaUrl ?? '',
    imageUrl: series.imageUrl.trim().isNotEmpty
        ? series.imageUrl
        : (first?.imageUrl ?? ''),
    userId: series.userId ?? series.uuid,
    rating: series.avgRating,
  );
}

bool isQuranEpisode(EpisodeModel episode) {
  final source = (episode.source ?? '').toLowerCase();
  return episode.uuid.startsWith('quran') || source.contains('quran');
}

/// Resolve a stored category token (enum name, display name, or Arabic label).
ListeningCategory? resolveListeningCategory(String raw) {
  final token = raw.trim();
  if (token.isEmpty) return null;

  for (final cat in ListeningCategory.values) {
    if (cat.name == token) return cat;
  }

  final lower = token.toLowerCase();
  for (final cat in ListeningCategory.values) {
    if (cat.name.toLowerCase() == lower) return cat;
  }

  for (final cat in ListeningCategory.values) {
    if (cat.displayName == token || cat.arabicName == token) return cat;
  }

  for (final cat in ListeningCategory.values) {
    if (cat.displayName.toLowerCase() == lower) return cat;
  }

  return null;
}

/// Favourite listening categories for the lucky wheel.
/// Shows only the user's favourites when available; otherwise a default mix.
List<ListeningCategory> luckyWheelCategories(List<String> favedCats) {
  final resolved = <ListeningCategory>[];
  for (final name in favedCats) {
    final cat = resolveListeningCategory(name);
    if (cat != null && !resolved.contains(cat)) {
      resolved.add(cat);
    }
  }
  if (resolved.isNotEmpty) return resolved;

  return const [
    ListeningCategory.comedy,
    ListeningCategory.technology,
    ListeningCategory.education,
    ListeningCategory.business,
    ListeningCategory.news,
    ListeningCategory.arts,
  ];
}

bool seriesMatchesCategory(PodcastSeriesModel series, ListeningCategory cat) {
  final genreNames = cat.genres.map((g) => g.name).toSet();
  return series.genres.any(genreNames.contains);
}

/// Pick a random series that matches [category] only (no cross-category fallback).
PodcastSeriesModel? pickLuckySeries({
  required List<PodcastSeriesModel> seriesList,
  required ListeningCategory category,
  Random? random,
}) {
  final rnd = random ?? Random();
  final matched = seriesList
      .where(
        (s) =>
            s.uuid.trim().isNotEmpty && seriesMatchesCategory(s, category),
      )
      .toList();
  if (matched.isEmpty) return null;
  return matched[rnd.nextInt(matched.length)];
}

EpisodeModel luckyEpisodeFromSeries(PodcastSeriesModel series) {
  final playable = series.episodes.where((e) => e.hasPlayableMedia).toList();
  if (playable.isNotEmpty) {
    return playable[Random().nextInt(playable.length)];
  }
  return representativeEpisodeForSeries(series);
}
