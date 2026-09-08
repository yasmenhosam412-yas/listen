import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import '../../../../../../main.dart';
import 'player_theme.dart';

class PlayerControls extends StatelessWidget {
  final bool playing;
  final bool isMediaLoaded;
  final bool isLoading;
  final VoidCallback onTogglePlayback;
  final VoidCallback onPlayInitial;

  const PlayerControls({
    super.key,
    required this.playing,
    required this.isMediaLoaded,
    required this.isLoading,
    required this.onTogglePlayback,
    required this.onPlayInitial,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ghostControl(
          icon: Icons.skip_previous_rounded,
          flip: isRtl,
          onPressed: () => audioHandler.skipToPrevious(),
        ),
        _ghostControl(
          icon: Icons.replay_5_rounded,
          flip: isRtl,
          size: 26,
          onPressed: () {
            final currentPos = audioHandler.player.position;
            final newPos = currentPos - const Duration(seconds: 5);
            audioHandler.seek(newPos < Duration.zero ? Duration.zero : newPos);
          },
        ),
        GestureDetector(
          onTap: isLoading
              ? null
              : (isMediaLoaded ? onTogglePlayback : onPlayInitial),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              gradient: PlayerTheme.playGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary2.withValues(alpha: 0.38),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.4,
                      ),
                    )
                  : Icon(
                      playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 42,
                      color: Colors.white,
                    ),
            ),
          ),
        ),
        _ghostControl(
          icon: Icons.forward_5_rounded,
          flip: isRtl,
          size: 26,
          onPressed: () {
            final currentPos = audioHandler.player.position;
            final totalDuration =
                audioHandler.player.duration ?? Duration.zero;
            final newPos = currentPos + const Duration(seconds: 5);
            audioHandler.seek(
              newPos > totalDuration ? totalDuration : newPos,
            );
          },
        ),
        _ghostControl(
          icon: Icons.skip_next_rounded,
          flip: isRtl,
          onPressed: () => audioHandler.skipToNext(),
        ),
      ],
    );
  }

  Widget _ghostControl({
    required IconData icon,
    required VoidCallback onPressed,
    bool flip = false,
    double size = 30,
  }) {
    return IconButton(
      onPressed: onPressed,
      style: IconButton.styleFrom(
        foregroundColor: PlayerTheme.ink,
        backgroundColor: PlayerTheme.surface,
        side: BorderSide(color: PlayerTheme.hairline),
        shape: const CircleBorder(),
        minimumSize: const Size(48, 48),
      ),
      icon: Transform.scale(
        scaleX: flip ? -1 : 1,
        child: Icon(icon, size: size),
      ),
    );
  }
}
