import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

/// Slim resume bar — keeps podcasts as the main focus above the fold.
class HomeContinueStrip extends StatelessWidget {
  const HomeContinueStrip({
    super.key,
    required this.lastListen,
    required this.onResume,
  });

  final LastListenEntity lastListen;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final ep = lastListen.episodeModel;
    final title = plainEpisodeTitle(ep.title);
    final isQuran = isQuranEpisode(ep);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Material(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onResume,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                if (!isQuran) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: ep.imageUrl.isNotEmpty
                          ? CompactCachedImage(
                              imageUrl: ep.imageUrl,
                              width: 36,
                              height: 36,
                              preset: NetworkImagePreset.mini,
                              errorWidget: (_) => const _ThumbFallback(),
                            )
                          : const _ThumbFallback(),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppTexts.continueListening,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary2.withValues(alpha: 0.9),
                        ),
                      ),
                      Text(
                        title.isEmpty ? ep.title : title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primary2],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFE8EEF5),
      child: Icon(Icons.headphones_rounded, color: AppColors.primary2, size: 18),
    );
  }
}
