import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

import '../../../../../../main.dart';

/// A calm, no-rules fidget activity placed inside the expanded player.
///
/// - Bubbles spawn while audio is playing and pause completely when paused.
/// - Bubbles drift up (or down when gravity is inverted) with a soft wobble.
/// - Tap a bubble to pop it with a light haptic + scale/fade animation.
/// - The counter and reset are pure feedback — there's no win/lose state.
class BubblePopActivity extends StatefulWidget {
  const BubblePopActivity({super.key, this.height = 220});

  final double height;

  @override
  State<BubblePopActivity> createState() => _BubblePopActivityState();
}

class _BubblePopActivityState extends State<BubblePopActivity>
    with SingleTickerProviderStateMixin {
  static const int _maxBubbles = 10;
  static const Duration _popDuration = Duration(milliseconds: 220);

  // When audio is playing we add a small speed boost so the field feels alive.
  static const double _playingSpeedBoost = 1.35;

  final List<_Bubble> _bubbles = [];
  final Random _rng = Random();
  late final Ticker _ticker;
  StreamSubscription<PlaybackState>? _playbackSub;

  Duration _lastTick = Duration.zero;
  Size _areaSize = Size.zero;
  int _popped = 0;
  bool _isPlaying = false;
  bool _invertGravity = false;
  bool _hasSeededInitial = false;

  @override
  void initState() {
    super.initState();
    _isPlaying = audioHandler.playbackState.value.playing;
    _playbackSub = audioHandler.playbackState.listen((state) {
      if (!mounted) return;
      final playing = state.playing;
      if (playing != _isPlaying) {
        setState(() => _isPlaying = playing);
      }
    });
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _playbackSub?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  double get _direction => _invertGravity ? 1.0 : -1.0;

  void _onTick(Duration elapsed) {
    if (_areaSize.isEmpty || !_isPlaying) {
      _lastTick = elapsed;
      return;
    }

    final dt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;

    // Guard against the first frame & background pauses producing huge deltas.
    if (dt <= 0 || dt > 0.25) return;

    while (_bubbles.where((b) => !b.popping).length < _maxBubbles) {
      _bubbles.add(_spawnBubble(initial: false));
    }

    setState(() {
      final boost = _playingSpeedBoost;
      for (final b in _bubbles) {
        b.y += b.vy * dt * _direction * boost;
        b.phase += dt;
      }
      _bubbles.removeWhere((b) => !b.popping && _isOffscreen(b));
    });
  }

  bool _isOffscreen(_Bubble b) {
    if (_invertGravity) {
      return b.y > _areaSize.height + b.radius * 2;
    }
    return b.y < -b.radius * 2;
  }

  _Bubble _spawnBubble({required bool initial}) {
    const palette = <Color>[
      AppColors.primary,
      AppColors.primary2,
      AppColors.amber,
      AppColors.purple,
    ];

    final radius = 16.0 + _rng.nextDouble() * 18.0;

    double yStart;
    if (initial) {
      yStart = _rng.nextDouble() * _areaSize.height;
    } else if (_invertGravity) {
      yStart = -radius - _rng.nextDouble() * 80.0;
    } else {
      yStart = _areaSize.height + radius + _rng.nextDouble() * 80.0;
    }

    return _Bubble(
      x: 0.08 + _rng.nextDouble() * 0.84,
      y: yStart,
      radius: radius,
      color: palette[_rng.nextInt(palette.length)],
      vy: 22.0 + _rng.nextDouble() * 34.0,
      phase: _rng.nextDouble() * pi * 2,
      wobble: 6.0 + _rng.nextDouble() * 14.0,
    );
  }

  void _toggleGravity() {
    HapticFeedback.selectionClick();
    setState(() {
      _invertGravity = !_invertGravity;
      // Recycle any non-popping bubbles so they re-enter from the correct
      // edge — otherwise they'd float past the wrong side at half speed.
      _bubbles.removeWhere((b) => !b.popping);
    });
  }

  void _pop(_Bubble b) {
    if (b.popping) return;
    HapticFeedback.selectionClick();
    setState(() {
      b.popping = true;
      _popped++;
    });
    Future.delayed(_popDuration, () {
      if (!mounted) return;
      setState(() => _bubbles.remove(b));
    });
  }

  void _reset() {
    HapticFeedback.lightImpact();
    setState(() {
      _bubbles.clear();
      _popped = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final surface = isDark
        ? theme.colorScheme.surface
        : Colors.white;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.06);
    final textPrimary = isDark
        ? Colors.white.withValues(alpha: 0.92)
        : const Color(0xFF1A1D24);
    final textMuted = isDark ? Colors.white60 : Colors.black54;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary,
                      AppColors.primary2,
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bubble_chart_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.bubblePopTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppTexts.bubblePopSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              _CounterPill(count: _popped, isDark: isDark),
              const SizedBox(width: 4),
              _HeaderIconButton(
                icon: _invertGravity
                    ? Icons.south_rounded
                    : Icons.north_rounded,
                color: _invertGravity ? AppColors.primary : textMuted,
                tooltip: AppTexts.bubblePopInvertGravity,
                onTap: _toggleGravity,
              ),
              _HeaderIconButton(
                icon: Icons.refresh_rounded,
                color: textMuted,
                tooltip: AppTexts.bubblePopReset,
                onTap: _reset,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: widget.height,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            const Color(0xFF0E1320),
                            const Color(0xFF1B1230),
                          ]
                        : [
                            const Color(0xFFEFF6FF),
                            const Color(0xFFF7ECFF),
                          ],
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final newSize = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    _areaSize = newSize;
                    if (!_hasSeededInitial && !newSize.isEmpty) {
                      _hasSeededInitial = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        setState(() {
                          for (var i = 0; i < _maxBubbles; i++) {
                            _bubbles.add(_spawnBubble(initial: true));
                          }
                        });
                      });
                    }

                    return Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        for (final b in _bubbles) _buildBubble(b, newSize),
                        if (!_isPlaying)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Center(
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 220),
                                  opacity: _isPlaying ? 0 : 1,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? 0.45 : 0.55,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.pause_circle_outline_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          AppTexts.bubblePopPausedHint,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(_Bubble b, Size area) {
    final wobbleOffset = sin(b.phase * 2) * b.wobble;
    final left = b.x * area.width - b.radius + wobbleOffset;
    final top = b.y - b.radius;

    return Positioned(
      left: left,
      top: top,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.0, end: b.popping ? 0.0 : 1.0),
        duration: b.popping ? _popDuration : Duration.zero,
        curve: Curves.easeOut,
        builder: (context, t, child) {
          final scale = b.popping ? 1.0 + (1.0 - t) * 0.6 : 1.0;
          return Opacity(
            opacity: t,
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _pop(b),
          child: SizedBox(
            width: b.radius * 2,
            height: b.radius * 2,
            child: CustomPaint(painter: _BubblePainter(color: b.color)),
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}

class _CounterPill extends StatelessWidget {
  const _CounterPill({required this.count, required this.isDark});

  final int count;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        AppTexts.bubblesPopped(count.toString()),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : AppColors.primary2,
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final body = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        radius: 0.95,
        colors: [
          color.withValues(alpha: 0.95),
          color.withValues(alpha: 0.55),
        ],
        stops: const [0.0, 1.0],
      ).createShader(rect);

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.35);

    final highlight = Paint()..color = Colors.white.withValues(alpha: 0.7);

    canvas.drawCircle(center, radius - 0.5, body);
    canvas.drawCircle(center, radius - 0.5, outline);
    canvas.drawCircle(
      center + Offset(-radius * 0.35, -radius * 0.4),
      radius * 0.18,
      highlight,
    );
  }

  @override
  bool shouldRepaint(covariant _BubblePainter old) => old.color != color;
}

class _Bubble {
  _Bubble({
    required this.x,
    required this.y,
    required this.radius,
    required this.color,
    required this.vy,
    required this.phase,
    required this.wobble,
  });

  double x;
  double y;
  double radius;
  Color color;
  double vy;
  double phase;
  double wobble;
  bool popping = false;
}
