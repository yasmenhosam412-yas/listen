import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_brand.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/listening_leaderboard_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> showTopListenerShareCard({
  required BuildContext context,
  required TopListenerEntry entry,
  int? rank,
}) {
  if (entry.points <= 0 && (rank == null || rank <= 0)) {
    Toasts.displayToast(AppTexts.homeTopListenersCheerSelf);
    return Future.value();
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HomePageTheme.surface,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _TopListenerShareSheet(
      entry: entry,
      rank: rank,
    ),
  );
}

class TopListenerSharePoster extends StatelessWidget {
  const TopListenerSharePoster({
    super.key,
    required this.entry,
    this.rank,
  });

  static const Size size = Size(320, 420);

  final TopListenerEntry entry;
  final int? rank;

  Color? get _medal {
    switch (rank) {
      case 1:
        return const Color(0xFFD4A017);
      case 2:
        return const Color(0xFF8E959C);
      case 3:
        return const Color(0xFFC67B3E);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final brand = AppBrand.nameFor(locale.languageCode);
    final name = entry.username.trim().isEmpty
        ? AppTexts.homeTopListenersYou
        : entry.username.trim();
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
    final medal = _medal;
    final rankLabel = rank == null || rank! <= 0
        ? AppTexts.topListenerShareRising
        : AppTexts.topListenerShareRank(rank!);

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
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF1A1714),
                        Color(0xFF2A2218),
                        Color(0xFF12100E),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: -50,
                  right: -30,
                  child: IgnorePointer(
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            (medal ?? AppColors.primary).withValues(alpha: 0.4),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              AppImages.noImage,
                              width: 28,
                              height: 28,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              brand,
                              style: const TextStyle(
                                color: Color(0xFFF4EFE6),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        AppTexts.homeTopListeners,
                        style: TextStyle(
                          color: const Color(0xFFF4EFE6).withValues(alpha: 0.7),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        rankLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: medal ?? const Color(0xFFF4EFE6),
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: medal ?? AppColors.primary,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (medal ?? AppColors.primary)
                                  .withValues(alpha: 0.35),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: entry.image.trim().isNotEmpty
                              ? CompactCachedImage(
                                  imageUrl: entry.image,
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                  errorWidget: (_) => _Initial(initial),
                                )
                              : _Initial(initial),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFF4EFE6),
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppTexts.homeTopListenersPoints(entry.points),
                        style: TextStyle(
                          color: const Color(0xFFF4EFE6).withValues(alpha: 0.7),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          AppTexts.topListenerShareCta,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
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

class _Initial extends StatelessWidget {
  const _Initial(this.initial);

  final String initial;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF3A322A),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Color(0xFFF4EFE6),
            fontSize: 36,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _TopListenerShareSheet extends StatefulWidget {
  const _TopListenerShareSheet({
    required this.entry,
    this.rank,
  });

  final TopListenerEntry entry;
  final int? rank;

  @override
  State<_TopListenerShareSheet> createState() => _TopListenerShareSheetState();
}

class _TopListenerShareSheetState extends State<_TopListenerShareSheet> {
  final GlobalKey _posterKey = GlobalKey();
  bool _busy = false;

  String get _caption => AppTexts.topListenerShareCaption(
        widget.rank == null || widget.rank! <= 0
            ? AppTexts.topListenerShareRising
            : '#${widget.rank}',
        widget.entry.points,
        AppBrand.nameFor(Localizations.localeOf(context).languageCode),
      );

  Future<void> _shareImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    try {
      if (kIsWeb) {
        await Share.share(_caption);
        return;
      }
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _posterKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('poster missing');
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('encode failed');

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/rawi_top_listener_${widget.entry.uid.hashCode}.png',
      );
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      if (!mounted) return;

      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [
          XFile(
            file.path,
            mimeType: 'image/png',
            name: 'rawi-top-listener.png',
          ),
        ],
        text: _caption,
        subject: AppTexts.homeTopListeners,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (mounted) Toasts.displayToast(AppTexts.topListenerShareFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 3,
              decoration: BoxDecoration(
                color: HomePageTheme.hairline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              AppTexts.topListenerShareTitle,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppTexts.topListenerShareSubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: FittedBox(
                child: RepaintBoundary(
                  key: _posterKey,
                  child: TopListenerSharePoster(
                    entry: widget.entry,
                    rank: widget.rank,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                onPressed: _busy ? null : _shareImage,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(
                  _busy ? AppTexts.pleaseWait : AppTexts.shareImage,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
