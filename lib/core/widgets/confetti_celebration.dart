import 'dart:async';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/utils/app_colors.dart';

String? _lastConfettiEpisodeUuid;
DateTime? _lastConfettiShownAt;

const _dedupeWindow = Duration(seconds: 4);

/// Returns false if confetti was already shown for [episodeUuid] recently.
bool showConfettiCelebration(
  BuildContext context, {
  String? episodeUuid,
}) {
  if (episodeUuid != null && !_shouldShowConfettiFor(episodeUuid)) {
    return false;
  }

  final overlayContext = _resolveOverlayContext(context);
  if (overlayContext == null) return false;

  final overlay = Overlay.maybeOf(overlayContext, rootOverlay: true);
  if (overlay == null) return false;

  if (episodeUuid != null) _markConfettiShown(episodeUuid);

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) => ConfettiCelebrationLayer(
      onFinished: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
  return true;
}

bool _shouldShowConfettiFor(String episodeUuid) {
  if (_lastConfettiEpisodeUuid != episodeUuid) return true;
  final shownAt = _lastConfettiShownAt;
  if (shownAt == null) return true;
  return DateTime.now().difference(shownAt) > _dedupeWindow;
}

void _markConfettiShown(String episodeUuid) {
  _lastConfettiEpisodeUuid = episodeUuid;
  _lastConfettiShownAt = DateTime.now();
}

BuildContext? _resolveOverlayContext(BuildContext context) {
  if (Overlay.maybeOf(context, rootOverlay: true) != null) return context;
  return AppRouter.instance.navigatorKey.currentContext;
}

/// In-widget confetti layer (e.g. on top of [ExpandedPlayer]).
class ConfettiCelebrationLayer extends StatefulWidget {
  const ConfettiCelebrationLayer({
    super.key,
    this.onFinished,
    this.episodeUuid,
  });

  final VoidCallback? onFinished;
  final String? episodeUuid;

  @override
  State<ConfettiCelebrationLayer> createState() =>
      _ConfettiCelebrationLayerState();

  /// Starts the layer only if not shown recently for [episodeUuid].
  static bool shouldPlay(String? episodeUuid) {
    if (episodeUuid == null) return true;
    return _shouldShowConfettiFor(episodeUuid);
  }

  static void markPlayed(String episodeUuid) => _markConfettiShown(episodeUuid);
}

class _ConfettiCelebrationLayerState extends State<ConfettiCelebrationLayer> {
  late final ConfettiController _controller;
  Timer? _removeTimer;

  static const _colors = [
    AppColors.primary,
    AppColors.primary2,
    AppColors.amber,
    AppColors.amberTwo,
    Colors.white,
  ];

  @override
  void initState() {
    super.initState();
    final uuid = widget.episodeUuid;
    if (uuid != null) _markConfettiShown(uuid);

    _controller = ConfettiController(
      duration: const Duration(milliseconds: 2500),
    )..play();
    _removeTimer = Timer(const Duration(milliseconds: 3200), () {
      widget.onFinished?.call();
    });
  }

  @override
  void dispose() {
    _removeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _controller,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: _colors,
              numberOfParticles: 36,
              maxBlastForce: 32,
              minBlastForce: 14,
              emissionFrequency: 0.04,
              gravity: 0.18,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConfettiWidget(
              confettiController: _controller,
              blastDirection: -3.14 / 2,
              blastDirectionality: BlastDirectionality.directional,
              shouldLoop: false,
              colors: _colors,
              numberOfParticles: 18,
              maxBlastForce: 24,
              minBlastForce: 10,
              emissionFrequency: 0.06,
              gravity: 0.15,
            ),
          ),
        ],
      ),
    );
  }
}
