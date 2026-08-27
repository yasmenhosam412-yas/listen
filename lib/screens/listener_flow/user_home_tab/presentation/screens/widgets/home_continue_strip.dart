import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';
import 'home_section_header.dart';

class HomeContinueStrip extends StatelessWidget {
  const HomeContinueStrip({
    super.key,
    required this.items,
    required this.onResume,
    required this.onRemove,
    required this.onClearAll,
  });

  final List<LastListenEntity> items;
  final ValueChanged<LastListenEntity> onResume;
  final ValueChanged<LastListenEntity> onRemove;
  final VoidCallback onClearAll;

  static const double _cardWidth = 124;
  static const double _coverSize = 124;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: HomeSectionHeader(title: AppTexts.continueListening),
                ),
                TextButton(
                  onPressed: () => _confirmClearAll(context),
                  style: TextButton.styleFrom(
                    foregroundColor: HomePageTheme.inkMuted,
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    AppTexts.clearAll,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 176,
            child: ListView.separated(
              key: const PageStorageKey<String>('home_continue_listening'),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                return _ContinueListenCard(
                  item: item,
                  cardWidth: _cardWidth,
                  coverSize: _coverSize,
                  onResume: () => onResume(item),
                  onRemove: () => _confirmRemove(context, item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    LastListenEntity item,
  ) async {
    final confirmed = await _confirm(
      context,
      title: AppTexts.removeContinueListening,
      message: AppTexts.removeContinueListeningConfirm,
      actionLabel: AppTexts.removeContinueListening,
    );
    if (confirmed != true) return;
    HapticFeedback.lightImpact();
    onRemove(item);
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await _confirm(
      context,
      title: AppTexts.clearContinueListening,
      message: AppTexts.clearContinueListeningConfirm,
      actionLabel: AppTexts.clearAll,
    );
    if (confirmed != true) return;
    HapticFeedback.lightImpact();
    onClearAll();
  }

  static Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String actionLabel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: HomePageTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(color: HomePageTheme.inkMuted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              AppTexts.cancel,
              style: TextStyle(color: HomePageTheme.inkMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueListenCard extends StatelessWidget {
  const _ContinueListenCard({
    required this.item,
    required this.cardWidth,
    required this.coverSize,
    required this.onResume,
    required this.onRemove,
  });

  final LastListenEntity item;
  final double cardWidth;
  final double coverSize;
  final VoidCallback onResume;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ep = item.episodeModel;
    final title = plainEpisodeTitle(ep.title);
    final isQuran = isQuranEpisode(ep);
    final progress = item.progressFraction;
    final timeLabel = _progressLabel(item);

    return SizedBox(
      width: cardWidth,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onResume,
          onLongPress: onRemove,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: coverSize,
                  height: coverSize,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (isQuran || ep.imageUrl.isEmpty)
                        const _ThumbFallback()
                      else
                        CompactCachedImage(
                          imageUrl: ep.imageUrl,
                          width: coverSize,
                          height: coverSize,
                          preset: NetworkImagePreset.mini,
                          errorWidget: (_) => const _ThumbFallback(),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0x88000000)],
                          ),
                        ),
                      ),
                      const Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(8, 8, 8, 12),
                          child: _PlayBadge(),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: _RemoveBadge(onTap: onRemove),
                      ),
                      if (progress != null)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(
                            height: 3,
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 3,
                              backgroundColor: Colors.white24,
                              color: AppColors.primary2,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title.isEmpty ? ep.title : title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              if (timeLabel.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  timeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _progressLabel(LastListenEntity item) {
    final position = item.position;
    final duration = item.duration;
    if (duration != null && duration.inSeconds > 0) {
      return '${_formatClock(position)} / ${_formatClock(duration)}';
    }
    if (position.inSeconds > 0) return _formatClock(position);
    return '';
  }

  static String _formatClock(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}

class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x99000000),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 26,
          height: 26,
          child: Icon(Icons.close_rounded, color: Colors.white, size: 16),
        ),
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  const _PlayBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary2],
        ),
      ),
      child: const Icon(
        Icons.play_arrow_rounded,
        color: Colors.white,
        size: 16,
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomePageTheme.canvas,
      child: const Icon(
        Icons.headphones_rounded,
        color: AppColors.primary2,
        size: 32,
      ),
    );
  }
}
