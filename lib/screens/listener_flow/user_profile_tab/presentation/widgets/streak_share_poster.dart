import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/utils/app_brand.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const Color _streakEmber = Color(0xFF1B0B06);
const Color _streakCoal = Color(0xFF3A1208);
const Color _streakFlame = Color(0xFFE85D04);
const Color _streakGlow = Color(0xFFFF6B35);

String streakWeekdayShort(BuildContext context, int weekday) {
  const en = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  const ar = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final labels = isAr ? ar : en;
  return labels[(weekday - 1) % 7];
}

Future<void> showStreakShareSheet({
  required BuildContext context,
  required ListeningStreakInfo info,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: _streakEmber,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _StreakShareSheet(info: info),
  );
}

class StreakSharePoster extends StatelessWidget {
  const StreakSharePoster({super.key, required this.info});

  static const Size size = Size(320, 428);

  final ListeningStreakInfo info;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final brand = AppBrand.nameFor(locale.languageCode);

    return Directionality(
      textDirection: Directionality.of(context),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.noScaling,
        ),
        child: SizedBox(
        width: size.width,
        height: size.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF2A0E08),
                      _streakEmber,
                      Color(0xFF4A160A),
                    ],
                  ),
                ),
              ),
              const Positioned(
                top: -70,
                right: -50,
                child: IgnorePointer(
                  child: SizedBox(
                    width: 220,
                    height: 220,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0x66FF6B35),
                            Color(0x00FF6B35),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(
                bottom: -40,
                left: -30,
                child: IgnorePointer(
                  child: SizedBox(
                    width: 180,
                    height: 180,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0x55FFB441),
                            Color(0x00FFB441),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            AppImages.noImage,
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            brand,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_streakGlow, Color(0xFFFFB441)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _streakGlow.withValues(alpha: 0.55),
                            blurRadius: 28,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: Colors.white,
                        size: 52,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '${info.currentStreak}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 72,
                        height: 0.95,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppTexts.streakDaysCount(info.currentStreak),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFFD7A8),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (i) {
                        final active = info.last7DaysActive[i];
                        final day = DateTime.now().subtract(
                          Duration(days: 6 - i),
                        );
                        return Column(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? AppColors.amberTwo
                                    : Colors.white.withValues(alpha: 0.08),
                                border: active
                                    ? null
                                    : Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.18,
                                        ),
                                      ),
                              ),
                              child: active
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Color(0xFF3A1208),
                                      size: 15,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              streakWeekdayShort(context, day.weekday),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                    if (info.longestStreak > 0) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.amberTwo.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          '${AppTexts.streakBest}  ${info.longestStreak}',
                          style: const TextStyle(
                            color: AppColors.amberTwo,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      AppTexts.streakShareFooter(brand),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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

class _StreakShareSheet extends StatefulWidget {
  const _StreakShareSheet({required this.info});

  final ListeningStreakInfo info;

  @override
  State<_StreakShareSheet> createState() => _StreakShareSheetState();
}

class _StreakShareSheetState extends State<_StreakShareSheet> {
  final GlobalKey _posterKey = GlobalKey();
  bool _sharing = false;

  Future<void> _shareImage() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    HapticFeedback.mediumImpact();
    try {
      if (kIsWeb) {
        await Share.share(AppTexts.streakShare(widget.info.currentStreak));
        return;
      }

      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _posterKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('poster missing');
      }
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('encode failed');

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/rawi_streak_${widget.info.currentStreak}.png',
      );
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      if (!mounted) return;

      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [
          XFile(
            file.path,
            mimeType: 'image/png',
            name: 'rawi-streak.png',
          ),
        ],
        text: AppTexts.streakShare(widget.info.currentStreak),
        subject: AppTexts.listeningStreak,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppTexts.streakShareFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppTexts.streakShareTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppTexts.streakShareSubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            FittedBox(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: _streakFlame.withValues(alpha: 0.35),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: RepaintBoundary(
                  key: _posterKey,
                  child: StreakSharePoster(info: widget.info),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _sharing ? null : _shareImage,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.amberTwo,
                  foregroundColor: _streakCoal,
                  disabledBackgroundColor: AppColors.amberTwo.withValues(
                    alpha: 0.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: _sharing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: _streakCoal,
                        ),
                      )
                    : const Icon(Icons.ios_share_rounded, size: 20),
                label: Text(
                  AppTexts.streakShareImage,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
