import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../coach_character.dart';

class CartoonCoachAvatar extends StatefulWidget {
  const CartoonCoachAvatar({
    super.key,
    required this.character,
    this.size = 88,
    this.animate = true,
    this.selected = false,
  });

  final CoachCharacter character;
  final double size;
  final bool animate;
  final bool selected;

  @override
  State<CartoonCoachAvatar> createState() => _CartoonCoachAvatarState();
}

class _CartoonCoachAvatarState extends State<CartoonCoachAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant CartoonCoachAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = widget.animate ? _controller.value : 0.5;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: widget.selected
                  ? [
                      BoxShadow(
                        color: widget.character.primary.withValues(alpha: 0.45),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: CustomPaint(
              painter: _CoachPainter(
                character: widget.character,
                t: t,
                selected: widget.selected,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CoachPainter extends CustomPainter {
  _CoachPainter({
    required this.character,
    required this.t,
    required this.selected,
  });

  final CoachCharacter character;
  final double t;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;

    // Motion offsets by style
    double bobY = 0;
    double swayX = 0;
    double scale = 1;
    switch (character.animStyle) {
      case CoachAnimStyle.bob:
        bobY = math.sin(t * math.pi) * r * 0.04;
        break;
      case CoachAnimStyle.bounce:
        bobY = -math.sin(t * math.pi) * r * 0.07;
        scale = 1 + math.sin(t * math.pi) * 0.03;
        break;
      case CoachAnimStyle.sway:
        swayX = math.sin(t * math.pi * 2) * r * 0.04;
        break;
      case CoachAnimStyle.sparkle:
        bobY = math.sin(t * math.pi) * r * 0.03;
        scale = 1 + math.sin(t * math.pi * 2) * 0.02;
        break;
      case CoachAnimStyle.pulse:
        scale = 1 + math.sin(t * math.pi) * 0.04;
        break;
    }

    canvas.save();
    canvas.translate(cx + swayX, cy + bobY);
    canvas.scale(scale);

    // Background disc
    final bg = Paint()
      ..shader = RadialGradient(
        colors: [
          character.secondary,
          character.primary.withValues(alpha: 0.85),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, bg);

    if (selected) {
      final ring = Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06;
      canvas.drawCircle(Offset.zero, r * 0.92, ring);
    }

    // Body / shirt
    final bodyPaint = Paint()..color = character.primary;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, r * 0.55),
        width: r * 1.15,
        height: r * 0.85,
      ),
      Radius.circular(r * 0.35),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    // Collar accent
    final collar = Paint()..color = character.accent;
    canvas.drawCircle(Offset(-r * 0.18, r * 0.22), r * 0.08, collar);
    canvas.drawCircle(Offset(r * 0.18, r * 0.22), r * 0.08, collar);

    // Head
    final skin = Paint()..color = character.skin;
    canvas.drawCircle(Offset(0, -r * 0.12), r * 0.42, skin);

    // Hair
    _paintHair(canvas, r);

    // Eyes (blink)
    final blink = (math.sin(t * math.pi * 2) > 0.92) ? 0.15 : 1.0;
    final eyePaint = Paint()..color = const Color(0xFF2B2B2B);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-r * 0.14, -r * 0.16),
        width: r * 0.1,
        height: r * 0.12 * blink,
      ),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(r * 0.14, -r * 0.16),
        width: r * 0.1,
        height: r * 0.12 * blink,
      ),
      eyePaint,
    );

    // Smile
    final smile = Paint()
      ..color = const Color(0xFF2B2B2B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.035
      ..strokeCap = StrokeCap.round;
    final smilePath = Path()
      ..moveTo(-r * 0.12, -r * 0.02)
      ..quadraticBezierTo(0, r * 0.08, r * 0.12, -r * 0.02);
    canvas.drawPath(smilePath, smile);

    // Cheek blush
    final blush = Paint()..color = character.accent.withValues(alpha: 0.45);
    canvas.drawCircle(Offset(-r * 0.26, -r * 0.02), r * 0.07, blush);
    canvas.drawCircle(Offset(r * 0.26, -r * 0.02), r * 0.07, blush);

    // Character props
    _paintProp(canvas, r, t);

    // Sparkles for Lulu
    if (character.animStyle == CoachAnimStyle.sparkle) {
      final sparkle = Paint()..color = Colors.white.withValues(alpha: 0.85);
      final a = t * math.pi * 2;
      canvas.drawCircle(
        Offset(math.cos(a) * r * 0.72, math.sin(a) * r * 0.55 - r * 0.2),
        r * 0.045,
        sparkle,
      );
      canvas.drawCircle(
        Offset(math.cos(a + 2) * r * 0.68, math.sin(a + 1) * r * 0.5 - r * 0.1),
        r * 0.03,
        sparkle,
      );
    }

    canvas.restore();
  }

  void _paintHair(Canvas canvas, double r) {
    final hair = Paint()..color = character.hair;
    switch (character.id) {
      case CoachCharacterId.noura:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.32),
            width: r * 0.95,
            height: r * 0.55,
          ),
          hair,
        );
        // Bangs
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, -r * 0.28),
              width: r * 0.7,
              height: r * 0.18,
            ),
            Radius.circular(r * 0.1),
          ),
          hair,
        );
        break;
      case CoachCharacterId.rami:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, -r * 0.38),
              width: r * 0.78,
              height: r * 0.28,
            ),
            Radius.circular(r * 0.08),
          ),
          hair,
        );
        break;
      case CoachCharacterId.lulu:
        // Twin buns
        canvas.drawCircle(Offset(-r * 0.32, -r * 0.42), r * 0.16, hair);
        canvas.drawCircle(Offset(r * 0.32, -r * 0.42), r * 0.16, hair);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.3),
            width: r * 0.85,
            height: r * 0.4,
          ),
          hair,
        );
        break;
      case CoachCharacterId.ziad:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.34),
            width: r * 0.8,
            height: r * 0.35,
          ),
          hair,
        );
        break;
      case CoachCharacterId.mira:
        // Long soft waves
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.28),
            width: r * 0.95,
            height: r * 0.5,
          ),
          hair,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(-r * 0.38, -r * 0.05),
            width: r * 0.28,
            height: r * 0.55,
          ),
          hair,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(r * 0.38, -r * 0.05),
            width: r * 0.28,
            height: r * 0.55,
          ),
          hair,
        );
        break;
      case CoachCharacterId.sara:
        // Sleek side-part bob
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(r * 0.04, -r * 0.3),
            width: r * 0.92,
            height: r * 0.48,
          ),
          hair,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(r * 0.36, -r * 0.08),
            width: r * 0.26,
            height: r * 0.45,
          ),
          hair,
        );
        break;
      case CoachCharacterId.omar:
        // Neat short cut
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, -r * 0.36),
              width: r * 0.74,
              height: r * 0.26,
            ),
            Radius.circular(r * 0.07),
          ),
          hair,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.3),
            width: r * 0.78,
            height: r * 0.28,
          ),
          hair,
        );
        break;
      case CoachCharacterId.yara:
        // High ponytail
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.3),
            width: r * 0.88,
            height: r * 0.42,
          ),
          hair,
        );
        canvas.drawCircle(Offset(r * 0.02, -r * 0.52), r * 0.14, hair);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(r * 0.08, -r * 0.62),
            width: r * 0.22,
            height: r * 0.3,
          ),
          hair,
        );
        break;
      case CoachCharacterId.kareem:
        // Soft curls + volume
        canvas.drawCircle(Offset(-r * 0.22, -r * 0.38), r * 0.16, hair);
        canvas.drawCircle(Offset(r * 0.22, -r * 0.38), r * 0.16, hair);
        canvas.drawCircle(Offset(0, -r * 0.44), r * 0.15, hair);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.3),
            width: r * 0.86,
            height: r * 0.38,
          ),
          hair,
        );
        break;
    }
  }

  void _paintProp(Canvas canvas, double r, double t) {
    switch (character.id) {
      case CoachCharacterId.noura:
        // Glasses
        final glass = Paint()
          ..color = const Color(0xFF2B2B2B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.03;
        canvas.drawCircle(Offset(-r * 0.14, -r * 0.16), r * 0.12, glass);
        canvas.drawCircle(Offset(r * 0.14, -r * 0.16), r * 0.12, glass);
        canvas.drawLine(
          Offset(-r * 0.02, -r * 0.16),
          Offset(r * 0.02, -r * 0.16),
          glass,
        );
        // Mini book
        final book = Paint()..color = character.accent;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(r * 0.28, r * 0.35, r * 0.28, r * 0.22),
            Radius.circular(r * 0.04),
          ),
          book,
        );
        break;
      case CoachCharacterId.rami:
        // Whistle
        final whistle = Paint()..color = character.accent;
        canvas.drawCircle(Offset(r * 0.02, r * 0.32), r * 0.08, whistle);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-r * 0.02, r * 0.28, r * 0.18, r * 0.08),
            Radius.circular(r * 0.04),
          ),
          whistle,
        );
        break;
      case CoachCharacterId.lulu:
        // Star wand tip
        final starPaint = Paint()..color = character.accent;
        _drawStar(
          canvas,
          Offset(r * 0.42, -r * 0.05 + math.sin(t * math.pi) * r * 0.04),
          r * 0.12,
          starPaint,
        );
        break;
      case CoachCharacterId.ziad:
        // Goggles / lab highlight
        final goggle = Paint()
          ..color = character.accent.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.04;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0, -r * 0.16),
              width: r * 0.55,
              height: r * 0.22,
            ),
            Radius.circular(r * 0.08),
          ),
          goggle,
        );
        break;
      case CoachCharacterId.mira:
        // Headphones
        final hp = Paint()
          ..color = character.primary.withValues(alpha: 0.95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.07
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(0, -r * 0.18),
            width: r * 0.95,
            height: r * 0.7,
          ),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          hp,
        );
        final cup = Paint()..color = character.primary;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(-r * 0.38, -r * 0.12),
              width: r * 0.14,
              height: r * 0.22,
            ),
            Radius.circular(r * 0.05),
          ),
          cup,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(r * 0.38, -r * 0.12),
              width: r * 0.14,
              height: r * 0.22,
            ),
            Radius.circular(r * 0.05),
          ),
          cup,
        );
        break;
      case CoachCharacterId.sara:
        // Magnifying glass
        final lens = Paint()
          ..color = character.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.035;
        canvas.drawCircle(Offset(r * 0.34, r * 0.28), r * 0.11, lens);
        canvas.drawLine(
          Offset(r * 0.42, r * 0.36),
          Offset(r * 0.54, r * 0.48),
          Paint()
            ..color = character.primary
            ..strokeWidth = r * 0.045
            ..strokeCap = StrokeCap.round,
        );
        break;
      case CoachCharacterId.omar:
        // Briefcase
        final casePaint = Paint()..color = character.accent;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(r * 0.34, r * 0.42),
              width: r * 0.28,
              height: r * 0.2,
            ),
            Radius.circular(r * 0.04),
          ),
          casePaint,
        );
        canvas.drawLine(
          Offset(r * 0.26, r * 0.34),
          Offset(r * 0.42, r * 0.34),
          Paint()
            ..color = character.primary
            ..strokeWidth = r * 0.03
            ..strokeCap = StrokeCap.round,
        );
        break;
      case CoachCharacterId.yara:
        // Music note
        final note = Paint()..color = character.accent;
        canvas.drawCircle(Offset(r * 0.34, r * 0.4), r * 0.07, note);
        canvas.drawLine(
          Offset(r * 0.4, r * 0.38),
          Offset(r * 0.4, r * 0.14 + math.sin(t * math.pi * 2) * r * 0.02),
          Paint()
            ..color = character.primary
            ..strokeWidth = r * 0.035
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(r * 0.4, r * 0.12, r * 0.12, r * 0.08),
            Radius.circular(r * 0.02),
          ),
          note,
        );
        break;
      case CoachCharacterId.kareem:
        // Mini scroll
        final scroll = Paint()..color = character.accent;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(r * 0.34, r * 0.4),
              width: r * 0.22,
              height: r * 0.28,
            ),
            Radius.circular(r * 0.05),
          ),
          scroll,
        );
        final line = Paint()
          ..color = character.primary.withValues(alpha: 0.55)
          ..strokeWidth = r * 0.02;
        canvas.drawLine(
          Offset(r * 0.28, r * 0.34),
          Offset(r * 0.4, r * 0.34),
          line,
        );
        canvas.drawLine(
          Offset(r * 0.28, r * 0.4),
          Offset(r * 0.38, r * 0.4),
          line,
        );
        break;
    }
  }

  void _drawStar(Canvas canvas, Offset c, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 4 * math.pi / 5;
      final p = Offset(c.dx + math.cos(a) * radius, c.dy + math.sin(a) * radius);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CoachPainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.selected != selected ||
        oldDelegate.character.id != character.id;
  }
}
