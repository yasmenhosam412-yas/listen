import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

class HomeMoodMix extends StatefulWidget {
  const HomeMoodMix({
    super.key,
    required this.favedCats,
    required this.seriesList,
    required this.lang,
    required this.onPlay,
  });

  final List<String> favedCats;
  final List<PodcastSeriesModel> seriesList;
  final String lang;
  final void Function(EpisodeModel episode, List<EpisodeModel> episodes) onPlay;

  @override
  State<HomeMoodMix> createState() => _HomeMoodMixState();
}

class _HomeMoodMixState extends State<HomeMoodMix>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  ListenMood? _selected;
  bool _finding = false;
  int _requestId = 0;
  PodcastSeriesModel? _resultSeries;
  EpisodeModel? _resultEpisode;
  ListeningCategory? _resultCategory;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _pick(ListenMood mood) async {
    if (_finding && _selected == mood) return;

    HapticFeedback.selectionClick();
    final id = ++_requestId;
    setState(() {
      _selected = mood;
      _finding = true;
      _resultSeries = null;
      _resultEpisode = null;
      _resultCategory = null;
    });
    _pulse.repeat(reverse: true);

    final rnd = Random();
    final category = pickMoodCategory(
      mood: mood,
      favedCats: widget.favedCats,
      random: rnd,
    );

    final series = await _resolveSeriesForCategory(category, rnd);
    if (!mounted || id != _requestId) return;

    _pulse.stop();
    _pulse.reset();

    if (series == null) {
      setState(() => _finding = false);
      Toasts.displayToast(AppTexts.homeMoodMixEmpty);
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _finding = false;
      _resultCategory = category;
      _resultSeries = series;
      _resultEpisode = surpriseEpisodeFromSeries(series);
    });
  }

  Future<PodcastSeriesModel?> _resolveSeriesForCategory(
    ListeningCategory category,
    Random rnd,
  ) async {
    final result = await sl<GetPodcastByGenres>().call(
      category.genres,
      widget.lang,
      page: 1 + rnd.nextInt(3),
      limitPerPage: 20,
    );

    return result.fold(
      (_) {
        return pickSurpriseSeries(
          seriesList: widget.seriesList,
          category: category,
          random: rnd,
        );
      },
      (content) {
        final pool = content.podcastSeries
            .where((s) => s.uuid.trim().isNotEmpty)
            .toList();
        if (pool.isEmpty) {
          return pickSurpriseSeries(
            seriesList: widget.seriesList,
            category: category,
            random: rnd,
          );
        }
        return pool[rnd.nextInt(pool.length)];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppColors.primary, AppColors.primary2],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTexts.homeMoodMix,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppTexts.homeMoodMixHint,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mood in ListenMood.values)
                    _MoodChip(
                      mood: mood,
                      selected: _selected == mood,
                      finding: _finding && _selected == mood,
                      pulse: _pulse,
                      onTap: () => _pick(mood),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final slide = Tween<Offset>(
                    begin: const Offset(0, 0.08),
                    end: Offset.zero,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(position: slide, child: child),
                  );
                },
                child: _finding
                    ? _FindingStage(
                        key: const ValueKey('finding'),
                        pulse: _pulse,
                      )
                    : _resultSeries != null && _resultEpisode != null
                    ? _MoodResultCard(
                        key: ValueKey(_resultSeries!.uuid),
                        series: _resultSeries!,
                        episode: _resultEpisode!,
                        category: _resultCategory,
                        onPlay: () {
                          HapticFeedback.lightImpact();
                          widget.onPlay(
                            _resultEpisode!,
                            _resultSeries!.episodes,
                          );
                        },
                        onAgain: _selected == null
                            ? null
                            : () => _pick(_selected!),
                      )
                    : const _IdleStage(key: ValueKey('idle')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoodChip extends StatelessWidget {
  const _MoodChip({
    required this.mood,
    required this.selected,
    required this.finding,
    required this.pulse,
    required this.onTap,
  });

  final ListenMood mood;
  final bool selected;
  final bool finding;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(mood);
    final bg = selected
        ? style.color
        : style.color.withValues(alpha: HomePageTheme.isDark ? 0.22 : 0.12);
    final fg = selected ? Colors.white : HomePageTheme.inkPrimary;

    final chip = Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(style.icon, size: 16, color: selected ? Colors.white : style.color),
              const SizedBox(width: 6),
              Text(
                style.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!finding) return chip;
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final t = 0.92 + pulse.value * 0.08;
        return Transform.scale(scale: t, child: child);
      },
      child: chip,
    );
  }
}

class _IdleStage extends StatelessWidget {
  const _IdleStage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 88,
      decoration: BoxDecoration(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.primary2.withValues(alpha: 0.85),
            size: 22,
          ),
          const SizedBox(width: 8),
          Text(
            AppTexts.homeMoodMixIdle,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FindingStage extends StatelessWidget {
  const _FindingStage({super.key, required this.pulse});

  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        return Container(
          height: 88,
          decoration: BoxDecoration(
            color: HomePageTheme.canvas,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.28 + pulse.value * 0.22),
            ),
          ),
          child: child,
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.primary2,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            AppTexts.homeMoodMixFinding,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primary2,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodResultCard extends StatelessWidget {
  const _MoodResultCard({
    super.key,
    required this.series,
    required this.episode,
    required this.category,
    required this.onPlay,
    required this.onAgain,
  });

  final PodcastSeriesModel series;
  final EpisodeModel episode;
  final ListeningCategory? category;
  final VoidCallback onPlay;
  final VoidCallback? onAgain;

  @override
  Widget build(BuildContext context) {
    final title = plainEpisodeTitle(
      episode.title.trim().isNotEmpty ? episode.title : series.name,
    );
    final imageUrl = episode.imageUrl.trim().isNotEmpty
        ? episode.imageUrl
        : series.imageUrl;

    return Material(
      color: HomePageTheme.canvas,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPlay,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: imageUrl.trim().isNotEmpty
                      ? CompactCachedImage(
                          imageUrl: imageUrl,
                          width: 64,
                          height: 64,
                          preset: NetworkImagePreset.thumb,
                          fit: BoxFit.cover,
                          errorWidget: (_) => const _ResultThumbFallback(),
                        )
                      : const _ResultThumbFallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.homeMoodMixResult,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary2.withValues(alpha: 0.95),
                      ),
                    ),
                    if (category != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        category!.displayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primary2],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  if (onAgain != null) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: onAgain,
                      child: Text(
                        AppTexts.homeMoodMixAgain,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultThumbFallback extends StatelessWidget {
  const _ResultThumbFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primary.withValues(alpha: 0.15),
      child: const Icon(Icons.podcasts_rounded, color: AppColors.primary2),
    );
  }
}

class _MoodStyle {
  const _MoodStyle({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;
}

_MoodStyle _styleFor(ListenMood mood) {
  switch (mood) {
    case ListenMood.chill:
      return _MoodStyle(
        label: AppTexts.homeMoodChill,
        icon: Icons.spa_rounded,
        color: const Color(0xFF0EA5A4),
      );
    case ListenMood.laugh:
      return _MoodStyle(
        label: AppTexts.homeMoodLaugh,
        icon: Icons.sentiment_very_satisfied_rounded,
        color: const Color(0xFFE89A2E),
      );
    case ListenMood.curious:
      return _MoodStyle(
        label: AppTexts.homeMoodCurious,
        icon: Icons.auto_awesome_rounded,
        color: AppColors.primary,
      );
    case ListenMood.grow:
      return _MoodStyle(
        label: AppTexts.homeMoodGrow,
        icon: Icons.eco_rounded,
        color: const Color(0xFF2F9E6A),
      );
    case ListenMood.stories:
      return _MoodStyle(
        label: AppTexts.homeMoodStories,
        icon: Icons.menu_book_rounded,
        color: AppColors.purple,
      );
    case ListenMood.focus:
      return _MoodStyle(
        label: AppTexts.homeMoodFocus,
        icon: Icons.center_focus_strong_rounded,
        color: AppColors.primary2,
      );
  }
}
