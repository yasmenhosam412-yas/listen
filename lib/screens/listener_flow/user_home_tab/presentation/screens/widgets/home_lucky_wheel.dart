import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

class HomeLuckyWheel extends StatefulWidget {
  const HomeLuckyWheel({
    super.key,
    required this.favedCats,
    required this.seriesList,
    required this.lang,
    required this.onPlay,
  });

  final List<String> favedCats;
  final List<PodcastSeriesModel> seriesList;
  final String lang;
  final void Function(EpisodeModel episode, List<EpisodeModel> episodes) onPlay;

  @override
  State<HomeLuckyWheel> createState() => _HomeLuckyWheelState();
}

class _HomeLuckyWheelState extends State<HomeLuckyWheel>
    with SingleTickerProviderStateMixin {
  static const _segmentColors = [
    Color(0xFF3E9BE8),
    Color(0xFF2172B3),
    Color(0xFF0EA5A4),
    Color(0xFF2563EB),
    Color(0xFF38BDF8),
    Color(0xFF0284C7),
    Color(0xFF14B8A6),
    Color(0xFF1D4ED8),
  ];

  late final AnimationController _controller;
  late List<ListeningCategory> _categories;

  double _baseTurns = 0;
  double _spinBegin = 0;
  double _spinEnd = 0;
  bool _spinning = false;
  bool _resolving = false;
  PodcastSeriesModel? _resultSeries;
  EpisodeModel? _resultEpisode;
  ListeningCategory? _landedCategory;

  @override
  void initState() {
    super.initState();
    _categories = luckyWheelCategories(widget.favedCats);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
  }

  @override
  void didUpdateWidget(covariant HomeLuckyWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_listEquals(oldWidget.favedCats, widget.favedCats)) {
      final next = luckyWheelCategories(widget.favedCats);
      // Cancel in-flight spin so index math can't go out of range.
      if (_spinning || _resolving || _controller.isAnimating) {
        _controller.stop();
        _spinning = false;
        _resolving = false;
        _resultSeries = null;
        _resultEpisode = null;
        _landedCategory = null;
        _baseTurns = 0;
        _spinBegin = 0;
        _spinEnd = 0;
      }
      _categories = next;
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _currentTurns {
    if (!_controller.isAnimating) return _baseTurns;
    final t = Curves.easeOutCubic.transform(_controller.value);
    return _spinBegin + (_spinEnd - _spinBegin) * t;
  }

  bool get _busy => _spinning || _resolving;

  Future<void> _spin() async {
    if (_spinning || _resolving || _categories.isEmpty) return;

    // Snapshot segments for this spin so later fav-cat updates can't invalidate indices.
    final spinCategories = List<ListeningCategory>.from(_categories);
    if (spinCategories.isEmpty) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _spinning = true;
      _resolving = false;
      _resultSeries = null;
      _resultEpisode = null;
      _landedCategory = null;
    });

    final rnd = Random();
    final n = spinCategories.length;
    final targetIndex = rnd.nextInt(n);
    final slice = 1.0 / n;
    final desiredMod = (1.0 - (targetIndex + 0.5) * slice) % 1.0;
    final currentMod = _baseTurns % 1.0;
    var delta = (desiredMod - currentMod) % 1.0;
    if (delta < 0) delta += 1.0;
    final extraTurns = 5 + rnd.nextInt(3);
    _spinBegin = _baseTurns;
    _spinEnd = _baseTurns + extraTurns + delta;

    _controller.reset();
    try {
      await _controller.forward();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _spinning = false;
        _resolving = false;
      });
      return;
    }
    if (!mounted) return;

    _baseTurns = _spinEnd % 1.0;
    final category = spinCategories[targetIndex.clamp(0, n - 1)];

    setState(() {
      _spinning = false;
      _resolving = true;
      _landedCategory = category;
      _categories = spinCategories;
    });

    final series = await _resolveSeriesForCategory(category, rnd);
    if (!mounted) return;

    if (series == null) {
      setState(() => _resolving = false);
      Toasts.displayToast(AppTexts.homeLuckyWheelEmpty);
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() {
      _resolving = false;
      _resultSeries = series;
      _resultEpisode = luckyEpisodeFromSeries(series);
    });
  }

  Future<PodcastSeriesModel?> _resolveSeriesForCategory(
    ListeningCategory category,
    Random rnd,
  ) async {
    final result = await sl<GetPodcastByGenres>().call(
      category.genres,
      widget.lang,
      page: 1 + rnd.nextInt(3),
      limitPerPage: 20,
    );

    return result.fold(
      (_) {
        return pickLuckySeries(
          seriesList: widget.seriesList,
          category: category,
          random: rnd,
        );
      },
      (content) {
        final pool = content.podcastSeries
            .where((s) => s.uuid.trim().isNotEmpty)
            .toList();
        if (pool.isEmpty) {
          return pickLuckySeries(
            seriesList: widget.seriesList,
            category: category,
            random: rnd,
          );
        }
        return pool[rnd.nextInt(pool.length)];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppColors.primary, AppColors.primary2],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTexts.homeLuckyWheel,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppTexts.homeLuckyWheelHint,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: SizedBox(
                  width: 236,
                  height: 256,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        top: 18,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            return Transform.rotate(
                              angle: _currentTurns * 2 * pi,
                              child: child,
                            );
                          },
                          child: CustomPaint(
                            size: const Size(220, 220),
                            painter: _WheelPainter(
                              labels: _categories
                                  .map((c) => c.displayName)
                                  .toList(),
                              colors: _segmentColors,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        child: CustomPaint(
                          size: const Size(22, 28),
                          painter: _PointerPainter(color: AppColors.primary2),
                        ),
                      ),
                      Positioned(
                        top: 18 + 110 - 34,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _busy ? null : _spin,
                            child: Ink(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: _busy
                                      ? [
                                          AppColors.primary.withValues(
                                            alpha: 0.75,
                                          ),
                                          AppColors.primary2.withValues(
                                            alpha: 0.75,
                                          ),
                                        ]
                                      : const [
                                          AppColors.primary,
                                          AppColors.primary2,
                                        ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary2.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: Center(
                                child: _busy
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        AppTexts.homeLuckyWheelSpin,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_spinning) ...[
                const SizedBox(height: 4),
                Text(
                  AppTexts.homeLuckyWheelSpinning,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ] else if (_resolving && _landedCategory != null) ...[
                const SizedBox(height: 4),
                Text(
                  _landedCategory!.displayName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary2,
                  ),
                ),
              ],
              if (_resultSeries != null && _resultEpisode != null) ...[
                const SizedBox(height: 12),
                _LuckyResultCard(
                  series: _resultSeries!,
                  episode: _resultEpisode!,
                  category: _landedCategory,
                  onPlay: () {
                    HapticFeedback.lightImpact();
                    widget.onPlay(_resultEpisode!, _resultSeries!.episodes);
                  },
                  onSpinAgain: _busy ? null : _spin,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LuckyResultCard extends StatelessWidget {
  const _LuckyResultCard({
    required this.series,
    required this.episode,
    required this.category,
    required this.onPlay,
    required this.onSpinAgain,
  });

  final PodcastSeriesModel series;
  final EpisodeModel episode;
  final ListeningCategory? category;
  final VoidCallback onPlay;
  final VoidCallback? onSpinAgain;

  @override
  Widget build(BuildContext context) {
    final title = plainEpisodeTitle(
      episode.title.trim().isNotEmpty ? episode.title : series.name,
    );
    final imageUrl = episode.imageUrl.trim().isNotEmpty
        ? episode.imageUrl
        : series.imageUrl;

    return Material(
      color: HomePageTheme.canvas,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPlay,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: imageUrl.trim().isNotEmpty
                      ? CompactCachedImage(
                          imageUrl: imageUrl,
                          width: 64,
                          height: 64,
                          preset: NetworkImagePreset.thumb,
                          fit: BoxFit.cover,
                          errorWidget: (_) => const _ResultThumbFallback(),
                        )
                      : const _ResultThumbFallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.homeLuckyWheelResult,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary2.withValues(alpha: 0.95),
                      ),
                    ),
                    if (category != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        category!.displayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primary2],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  if (onSpinAgain != null) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: onSpinAgain,
                      child: Text(
                        AppTexts.homeLuckyWheelAgain,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultThumbFallback extends StatelessWidget {
  const _ResultThumbFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primary.withValues(alpha: 0.15),
      child: const Icon(Icons.podcasts_rounded, color: AppColors.primary2),
    );
  }
}

class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 4)
      ..lineTo(size.width, 4)
      ..close();
    canvas.drawShadow(path, Colors.black54, 4, true);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset(size.width / 2, 6),
      3.5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _PointerPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({required this.labels, required this.colors});

  final List<String> labels;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final n = labels.length;
    if (n == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final slice = 2 * pi / n;
    // Start at top (−π/2) so segment 0 begins under the pointer.
    var start = -pi / 2;

    for (var i = 0; i < n; i++) {
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = colors[i % colors.length];
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        slice,
        true,
        paint,
      );

      // Segment divider
      final divider = Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final x = center.dx + radius * cos(start);
      final y = center.dy + radius * sin(start);
      canvas.drawLine(center, Offset(x, y), divider);

      // Label along the mid-angle
      final mid = start + slice / 2;
      final labelRadius = radius * 0.62;
      final lx = center.dx + labelRadius * cos(mid);
      final ly = center.dy + labelRadius * sin(mid);
      final label = labels[i];
      final short = label.length > 12 ? '${label.substring(0, 11)}…' : label;

      canvas.save();
      canvas.translate(lx, ly);
      // Keep text upright-ish relative to segment
      var textAngle = mid + pi / 2;
      if (cos(mid) < 0) textAngle += pi;
      canvas.rotate(textAngle);

      final tp = TextPainter(
        text: TextSpan(
          text: short,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Colors.black38, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: radius * 0.55);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();

      start += slice;
    }

    // Outer ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white.withValues(alpha: 0.9),
    );

    // Inner hub ring (spin button sits on top)
    canvas.drawCircle(
      center,
      40,
      Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.12),
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) {
    if (oldDelegate.labels.length != labels.length) return true;
    for (var i = 0; i < labels.length; i++) {
      if (oldDelegate.labels[i] != labels[i]) return true;
    }
    return false;
  }
}
