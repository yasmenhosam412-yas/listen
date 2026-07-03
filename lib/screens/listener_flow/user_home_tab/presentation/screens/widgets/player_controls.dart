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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: PlayerTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: PlayerTheme.hairline),
        boxShadow: PlayerTheme.cardShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _circleControl(
            icon: Icons.skip_previous_rounded,
            flip: isRtl,
            onPressed: () => audioHandler.skipToPrevious(),
          ),
          _circleControl(
            icon: Icons.replay_5_rounded,
            flip: isRtl,
            size: 22,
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
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                gradient: PlayerTheme.playGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x452172B3),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Icon(
                        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        size: 40,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
          _circleControl(
            icon: Icons.forward_5_rounded,
            flip: isRtl,
            size: 22,
            onPressed: () {
              final currentPos = audioHandler.player.position;
              final totalDuration = audioHandler.player.duration ?? Duration.zero;
              final newPos = currentPos + const Duration(seconds: 5);
              audioHandler.seek(newPos > totalDuration ? totalDuration : newPos);
            },
          ),
          _circleControl(
            icon: Icons.skip_next_rounded,
            flip: isRtl,
            onPressed: () => audioHandler.skipToNext(),
          ),
        ],
      ),
    );
  }

  Widget _circleControl({
    required IconData icon,
    required VoidCallback onPressed,
    bool flip = false,
    double size = 28,
  }) {
    return Material(
      color: PlayerTheme.canvas,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Transform.scale(
              scaleX: flip ? -1 : 1,
              child: Icon(icon, color: AppColors.primary2, size: size),
            ),
          ),
        ),
      ),
    );
  }
}
