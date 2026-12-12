import 'dart:math';

import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

enum EpisodeSheetOrder { oldest, newest }

/// Oldest/newest order, plus one episode chosen by the Random button.
class EpisodeSheetOrderState {
  EpisodeSheetOrder order = EpisodeSheetOrder.oldest;
  String? focusedId;

  void select(EpisodeSheetOrder next) {
    order = next;
    focusedId = null;
  }

  void showRandom(List<EpisodeModel> episodes) {
    if (episodes.isEmpty) return;
    final playable = [
      for (final episode in episodes)
        if (episode.hasPlayableMedia || isQuranEpisode(episode)) episode,
    ];
    final source = playable.isNotEmpty ? playable : episodes;
    var index = Random().nextInt(source.length);
    if (source.length > 1 && source[index].uuid == focusedId) {
      index = (index + 1) % source.length;
    }
    focusedId = source[index].uuid;
  }

  List<EpisodeModel> apply(List<EpisodeModel> episodes) {
    if (episodes.length < 2) return episodes;
    if (episodes.any(isQuranEpisode)) {
      final newest = order == EpisodeSheetOrder.newest;
      final sorted = List<EpisodeModel>.from(episodes)
        ..sort((a, b) {
          final left = quranSurahNumber(a) ?? 0;
          final right = quranSurahNumber(b) ?? 0;
          final bySurah = left.compareTo(right);
          return newest ? -bySurah : bySurah;
        });
      return sorted;
    }
    return order == EpisodeSheetOrder.newest
        ? EpisodeModel.newestFirst(episodes)
        : EpisodeModel.oldestFirst(episodes);
  }

  List<EpisodeModel> visible(List<EpisodeModel> ordered) {
    final id = focusedId;
    if (id == null || id.isEmpty) return ordered;
    for (final episode in ordered) {
      if (episode.uuid == id) return [episode];
    }
    return ordered;
  }
}

class EpisodeSheetOrderBar extends StatelessWidget {
  const EpisodeSheetOrderBar({
    super.key,
    required this.order,
    required this.onChanged,
    required this.onRandom,
  });

  final EpisodeSheetOrder order;
  final ValueChanged<EpisodeSheetOrder> onChanged;
  final VoidCallback onRandom;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: HomePageTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: HomePageTheme.hairline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _OrderPill(
                    label: AppTexts.notificationsOldest,
                    selected: order == EpisodeSheetOrder.oldest,
                    onTap: () => onChanged(EpisodeSheetOrder.oldest),
                  ),
                ),
                Expanded(
                  child: _OrderPill(
                    label: AppTexts.notificationsNewest,
                    selected: order == EpisodeSheetOrder.newest,
                    onTap: () => onChanged(EpisodeSheetOrder.newest),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        EpisodeRandomButton(onPressed: onRandom),
      ],
    );
  }
}

class EpisodeRandomButton extends StatelessWidget {
  const EpisodeRandomButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.inkPrimary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shuffle_rounded,
                size: 16,
                color: HomePageTheme.canvas,
              ),
              const SizedBox(width: 6),
              Text(
                AppTexts.episodeOrderRandom,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: HomePageTheme.canvas,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderPill extends StatelessWidget {
  const _OrderPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? HomePageTheme.inkPrimary : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? HomePageTheme.canvas : HomePageTheme.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
