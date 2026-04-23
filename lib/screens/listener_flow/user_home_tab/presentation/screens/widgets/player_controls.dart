import 'package:flutter/material.dart';
import '../../../../../../main.dart';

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
        IconButton(
          icon: Transform.scale(
            scaleX: isRtl ? -1 : 1,
            child: const Icon(
              Icons.skip_previous_rounded,
              color: Color(0xFF1F2937),
              size: 48,
            ),
          ),
          onPressed: () => audioHandler.skipToPrevious(),
        ),
        IconButton(
          icon: Transform.scale(
            scaleX: isRtl ? -1 : 1,
            child: const Icon(
              Icons.replay_5_rounded,
              color: Color(0xFF1F2937),
              size: 34,
            ),
          ),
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
            duration: const Duration(milliseconds: 200),
            height: 88,
            width: 88,
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    )
                  : Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 52,
                      color: Colors.white,
                    ),
            ),
          ),
        ),
        IconButton(
          icon: Transform.scale(
            scaleX: isRtl ? -1 : 1,
            child: const Icon(
              Icons.forward_5_rounded,
              color: Color(0xFF1F2937),
              size: 34,
            ),
          ),
          onPressed: () {
            final currentPos = audioHandler.player.position;
            final totalDuration = audioHandler.player.duration ?? Duration.zero;
            final newPos = currentPos + const Duration(seconds: 5);
            audioHandler.seek(newPos > totalDuration ? totalDuration : newPos);
          },
        ),
        IconButton(
          icon: Transform.scale(
            scaleX: isRtl ? -1 : 1,
            child: const Icon(
              Icons.skip_next_rounded,
              color: Color(0xFF1F2937),
              size: 48,
            ),
          ),
          onPressed: () => audioHandler.skipToNext(),
        ),
      ],
    );
  }
}
