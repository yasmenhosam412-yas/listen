import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';

/// Full-screen, large-tap controls for listening while driving.
class DriverModeView extends StatelessWidget {
  const DriverModeView({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.playing,
    required this.isLoading,
    required this.isMediaLoaded,
    required this.onTogglePlayback,
    required this.onPlayInitial,
    required this.onExit,
  });

  final String title;
  final String imageUrl;
  final bool playing;
  final bool isLoading;
  final bool isMediaLoaded;
  final VoidCallback onTogglePlayback;
  final VoidCallback onPlayInitial;
  final VoidCallback onExit;

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: const Color(0xFF0B1220),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + bottom * 0.2),
            child: Column(
              children: [
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: onExit,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                      label: Text(
                        AppTexts.driverModeExit,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary2.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.directions_car_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppTexts.driverMode,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _art(imageUrl),
                      const SizedBox(height: 28),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppTexts.driverModeHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 28),
                      StreamBuilder<Duration>(
                        stream: audioHandler.player.positionStream,
                        initialData: audioHandler.player.position,
                        builder: (context, snap) {
                          final position =
                              snap.data ?? audioHandler.player.position;
                          final total =
                              audioHandler.mediaItem.value?.duration ??
                              Duration.zero;
                          final progress = total.inMilliseconds <= 0
                              ? 0.0
                              : (position.inMilliseconds /
                                        total.inMilliseconds)
                                    .clamp(0.0, 1.0);
                          final remaining = total > position
                              ? total - position
                              : Duration.zero;

                          return Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 8,
                                  backgroundColor: Colors.white12,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        AppColors.primary,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _fmt(position),
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '-${_fmt(remaining)}',
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _DriverAction(
                        label: AppTexts.driverModeBack15,
                        icon: Icons.fast_rewind_rounded,
                        flip: isRtl,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          final pos = audioHandler.player.position;
                          final next = pos - const Duration(seconds: 15);
                          audioHandler.seek(
                            next < Duration.zero ? Duration.zero : next,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DriverAction(
                        label: AppTexts.driverModeForward30,
                        icon: Icons.fast_forward_rounded,
                        flip: isRtl,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          final pos = audioHandler.player.position;
                          final total =
                              audioHandler.mediaItem.value?.duration ??
                              Duration.zero;
                          var next = pos + const Duration(seconds: 30);
                          if (total > Duration.zero && next > total) {
                            next = total;
                          }
                          audioHandler.seek(next);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DriverAction(
                        label: AppTexts.premiumDriverSkip60,
                        icon: Icons.fast_forward_rounded,
                        flip: isRtl,
                        onTap: () {
                          final ctx = context;
                          if (!PremiumAccess.guard(
                            ctx,
                            toast: AppTexts.premiumDriverLocked,
                          )) {
                            return;
                          }
                          HapticFeedback.mediumImpact();
                          final pos = audioHandler.player.position;
                          final total =
                              audioHandler.mediaItem.value?.duration ??
                              Duration.zero;
                          var next = pos + const Duration(seconds: 60);
                          if (total > Duration.zero && next > total) {
                            next = total;
                          }
                          audioHandler.seek(next);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _DriverRoundButton(
                      icon: Icons.skip_previous_rounded,
                      flip: isRtl,
                      size: 72,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        audioHandler.skipToPrevious();
                      },
                    ),
                    _DriverPlayButton(
                      playing: playing,
                      isLoading: isLoading,
                      onTap: () {
                        HapticFeedback.heavyImpact();
                        if (isLoading) return;
                        if (isMediaLoaded) {
                          onTogglePlayback();
                        } else {
                          onPlayInitial();
                        }
                      },
                    ),
                    _DriverRoundButton(
                      icon: Icons.skip_next_rounded,
                      flip: isRtl,
                      size: 72,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        audioHandler.skipToNext();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _art(String url) {
    final optimized = url.trim().isEmpty
        ? ''
        : NetworkImageUrlOptimizer.optimize(url, NetworkImagePreset.thumb);

    return Container(
      width: 160,
      height: 160,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: PlayerTheme.artShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: optimized.isEmpty
          ? const ColoredBox(
              color: Color(0xFF1E2A3A),
              child: Icon(
                Icons.podcasts_rounded,
                size: 64,
                color: AppColors.primary,
              ),
            )
          : CachedNetworkImage(
              imageUrl: optimized,
              fit: BoxFit.cover,
              memCacheWidth: 320,
              memCacheHeight: 320,
              placeholder: (_, __) => const ColoredBox(
                color: Color(0xFF1E2A3A),
              ),
              errorWidget: (_, __, ___) => const ColoredBox(
                color: Color(0xFF1E2A3A),
                child: Icon(
                  Icons.podcasts_rounded,
                  size: 64,
                  color: AppColors.primary,
                ),
              ),
            ),
    );
  }
}

class _DriverPlayButton extends StatelessWidget {
  const _DriverPlayButton({
    required this.playing,
    required this.isLoading,
    required this.onTap,
  });

  final bool playing;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Ink(
          width: 108,
          height: 108,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: PlayerTheme.playGradient,
            boxShadow: [
              BoxShadow(
                color: Color(0x662172B3),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  )
                : Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 56,
                  ),
          ),
        ),
      ),
    );
  }
}

class _DriverRoundButton extends StatelessWidget {
  const _DriverRoundButton({
    required this.icon,
    required this.onTap,
    this.size = 64,
    this.flip = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Ink(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(color: Colors.white24),
          ),
          child: Center(
            child: Transform.flip(
              flipX: flip,
              child: Icon(icon, color: Colors.white, size: size * 0.42),
            ),
          ),
        ),
      ),
    );
  }
}

class _DriverAction extends StatelessWidget {
  const _DriverAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.flip = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.flip(
                flipX: flip,
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact entry chip used in the normal expanded player.
class DriverModeEntryChip extends StatelessWidget {
  const DriverModeEntryChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: PlayerTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PlayerTheme.hairline),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.directions_car_rounded,
                  color: AppColors.amberTwo,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.driverMode,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: PlayerTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppTexts.driverModeSubtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: PlayerTheme.inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: PlayerTheme.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
