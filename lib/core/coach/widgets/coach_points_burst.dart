import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_character.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/coach_points_store.dart';
import 'package:liste/core/coach/widgets/cartoon_coach_avatar.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';

/// Full-screen overlay: coach celebrates newly earned points.
bool showCoachPointsAnimation(
  BuildContext context, {
  required CoachPointsAward award,
  required CoachCharacter coach,
  String? subtitle,
}) {
  if (!award.granted) return false;

  final overlayContext = _resolveOverlayContext(context);
  if (overlayContext == null) return false;
  final overlay = Overlay.maybeOf(overlayContext, rootOverlay: true);
  if (overlay == null) return false;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => CoachPointsBurst(
      points: award.points,
      total: award.total,
      coach: coach,
      reason: award.reason,
      subtitle: subtitle,
      onFinished: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
  return true;
}

BuildContext? _resolveOverlayContext(BuildContext context) {
  if (Overlay.maybeOf(context, rootOverlay: true) != null) return context;
  return AppRouter.instance.navigatorKey.currentContext;
}

CoachCubit? _coachCubitFrom(BuildContext context) {
  try {
    return context.read<CoachCubit>();
  } catch (_) {}
  final root = AppRouter.instance.navigatorKey.currentContext;
  if (root == null) return null;
  try {
    return root.read<CoachCubit>();
  } catch (_) {
    return null;
  }
}

/// Awards reflection/note points once per episode and plays the burst animation.
Future<bool> awardAndAnimateCoachNotePoints(
  BuildContext context, {
  required String episodeId,
}) async {
  final id = episodeId.trim();
  if (id.isEmpty) return false;
  final cubit = _coachCubitFrom(context);
  if (cubit == null) return false;

  CoachPointsAward award;
  try {
    award = await cubit.awardReflectionPoints(id);
  } catch (_) {
    return false;
  }
  if (!award.granted) return false;

  final coach = cubit.state.character;
  final subtitle = AppTexts.coachPointsEarnedReflection(
    award.points,
    cubit.state.displayName,
  );

  void show() {
    final root = AppRouter.instance.navigatorKey.currentContext ?? context;
    final shown = showCoachPointsAnimation(
      root,
      award: award,
      coach: coach,
      subtitle: subtitle,
    );
    if (!shown) {
      Toasts.displayToast(subtitle);
    }
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => show());
  return true;
}

class CoachPointsBurst extends StatefulWidget {
  const CoachPointsBurst({
    super.key,
    required this.points,
    required this.total,
    required this.coach,
    required this.reason,
    required this.onFinished,
    this.subtitle,
  });

  final int points;
  final int total;
  final CoachCharacter coach;
  final CoachPointReason reason;
  final VoidCallback onFinished;
  final String? subtitle;

  @override
  State<CoachPointsBurst> createState() => _CoachPointsBurstState();
}

class _CoachPointsBurstState extends State<CoachPointsBurst>
    with TickerProviderStateMixin {
  late final AnimationController _main;
  late final AnimationController _float;
  late final AnimationController _sparkle;
  Timer? _doneTimer;

  late final Animation<double> _fadeIn;
  late final Animation<double> _scale;
  late final Animation<double> _rise;
  late final Animation<double> _fadeOut;

  final _rnd = math.Random();
  late final List<_Spark> _sparks;

  @override
  void initState() {
    super.initState();

    _sparks = List.generate(14, (_) {
      final angle = _rnd.nextDouble() * math.pi * 2;
      final dist = 48 + _rnd.nextDouble() * 90;
      return _Spark(
        dx: math.cos(angle) * dist,
        dy: math.sin(angle) * dist,
        size: 4 + _rnd.nextDouble() * 7,
        delay: _rnd.nextDouble() * 0.35,
        color: [
          widget.coach.primary,
          widget.coach.accent,
          widget.coach.secondary,
          Colors.white,
        ][_rnd.nextInt(4)],
      );
    });

    _main = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _sparkle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();

    _fadeIn = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.0, 0.18, curve: Curves.easeOut),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.35, end: 1.18)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.18, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 45),
    ]).animate(_main);
    _rise = Tween<double>(begin: 28, end: -36).animate(
      CurvedAnimation(
        parent: _main,
        curve: const Interval(0.12, 0.85, curve: Curves.easeOutCubic),
      ),
    );
    _fadeOut = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.72, 1.0, curve: Curves.easeIn),
    );

    _main.forward();
    _doneTimer = Timer(const Duration(milliseconds: 2300), widget.onFinished);
  }

  @override
  void dispose() {
    _doneTimer?.cancel();
    _main.dispose();
    _float.dispose();
    _sparkle.dispose();
    super.dispose();
  }

  String get _title {
    switch (widget.reason) {
      case CoachPointReason.listen:
        return AppTexts.coachPointsBurstListen;
      case CoachPointReason.reflection:
        return AppTexts.coachPointsBurstReflect;
      case CoachPointReason.playlist:
        return AppTexts.coachPointsBurstPlaylist;
      case CoachPointReason.challenge:
        return AppTexts.coachPointsBurstChallenge;
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = widget.subtitle ??
        AppTexts.coachPointsEarnedListen(widget.points, widget.coach.name);

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([_main, _float, _sparkle]),
        builder: (context, _) {
          final opacity =
              (_fadeIn.value * (1.0 - _fadeOut.value)).clamp(0.0, 1.0);
          final bob = math.sin(_float.value * math.pi) * 6;

          return Material(
            color: Colors.black.withValues(alpha: 0.28 * opacity),
            child: Center(
              child: Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, _rise.value + bob),
                  child: Transform.scale(
                    scale: _scale.value,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 160,
                          height: 160,
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              for (final spark in _sparks)
                                _buildSpark(spark),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: widget.coach.primary
                                          .withValues(alpha: 0.55),
                                      blurRadius: 28,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: CartoonCoachAvatar(
                                  character: widget.coach,
                                  size: 96,
                                  selected: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '+${widget.points}',
                          style: TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.w900,
                            height: 1,
                            letterSpacing: -1.5,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: widget.coach.primary,
                                blurRadius: 18,
                              ),
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: widget.coach.primary,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: widget.coach.primary
                                    .withValues(alpha: 0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            _title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          AppTexts.coachPointsTotal(widget.total),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.95),
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            shadows: const [
                              Shadow(
                                color: Colors.black54,
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSpark(_Spark spark) {
    final t = ((_sparkle.value - spark.delay) / (1 - spark.delay))
        .clamp(0.0, 1.0);
    final eased = Curves.easeOut.transform(t);
    final opacity = (1.0 - eased).clamp(0.0, 1.0);
    return Transform.translate(
      offset: Offset(spark.dx * eased, spark.dy * eased),
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: spark.size,
          height: spark.size,
          decoration: BoxDecoration(
            color: spark.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: spark.color.withValues(alpha: 0.7),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Spark {
  const _Spark({
    required this.dx,
    required this.dy,
    required this.size,
    required this.delay,
    required this.color,
  });

  final double dx;
  final double dy;
  final double size;
  final double delay;
  final Color color;
}
