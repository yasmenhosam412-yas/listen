import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_brand.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/episode_share.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showEpisodeShareCard({
  required BuildContext context,
  required EpisodeModel episode,
  String? source,
}) {
  if (episode.uuid.trim().isEmpty) {
    Toasts.displayToast(AppTexts.unableToShare);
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
    builder: (_) => _EpisodeShareSheet(
      episode: episode,
      source: source,
    ),
  );
}

class EpisodeSharePoster extends StatelessWidget {
  const EpisodeSharePoster({
    super.key,
    required this.episode,
    this.source,
  });

  static const Size size = Size(320, 420);

  final EpisodeModel episode;
  final String? source;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final brand = AppBrand.nameFor(locale.languageCode);
    final title = episode.title
        .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final src = (source ?? episode.source ?? '').trim();
    final imageUrl = episode.imageUrl.trim();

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
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF1A1714),
                        Color(0xFF2C241C),
                        Color(0xFF14110E),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: -60,
                  left: -40,
                  child: IgnorePointer(
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.35),
                            AppColors.primary.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      const SizedBox(height: 18),
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: imageUrl.isEmpty
                                  ? Image.asset(
                                      AppImages.noImage,
                                      fit: BoxFit.cover,
                                    )
                                  : CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => ColoredBox(
                                        color: Colors.white12,
                                        child: Image.asset(
                                          AppImages.noImage,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      errorWidget: (_, __, ___) => Image.asset(
                                        AppImages.noImage,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title.isEmpty ? brand : title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFF4EFE6),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      if (src.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          src,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: const Color(0xFFF4EFE6).withValues(alpha: 0.65),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          AppTexts.listenWithMe,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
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

class _EpisodeShareSheet extends StatefulWidget {
  const _EpisodeShareSheet({
    required this.episode,
    this.source,
  });

  final EpisodeModel episode;
  final String? source;

  @override
  State<_EpisodeShareSheet> createState() => _EpisodeShareSheetState();
}

class _EpisodeShareSheetState extends State<_EpisodeShareSheet> {
  final GlobalKey _posterKey = GlobalKey();
  bool _busy = false;

  String get _link => EpisodeShare.urlFor(
        widget.episode,
        source: widget.source,
      );

  String get _caption => AppTexts.episodeShareCaption(
        widget.episode.title.trim().isEmpty
            ? AppBrand.shortNameFor(
                Localizations.localeOf(context).languageCode,
              )
            : widget.episode.title
                .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim(),
        _link,
      );

  Future<File?> _capturePoster() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary = _posterKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return null;
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/rawi_episode_${widget.episode.uuid.hashCode}.png',
    );
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    return file;
  }

  Future<void> _shareWhatsApp() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.selectionClick();
    try {
      final uri = Uri.parse(
        'https://wa.me/?text=${Uri.encodeComponent(_caption)}',
      );
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        await Share.share(_caption);
      }
    } catch (_) {
      try {
        await Share.share(_caption);
      } catch (_) {
        if (mounted) Toasts.displayToast(AppTexts.episodeShareFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    try {
      if (kIsWeb) {
        await Share.share(_caption);
        return;
      }
      final file = await _capturePoster();
      if (file == null) throw StateError('poster missing');
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [
          XFile(
            file.path,
            mimeType: 'image/png',
            name: 'rawi-episode.png',
          ),
        ],
        text: _caption,
        subject: AppTexts.listenWithMe,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (mounted) Toasts.displayToast(AppTexts.episodeShareFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareLink() async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.selectionClick();
    try {
      await Clipboard.setData(ClipboardData(text: _link));
      await Share.share(_link);
      if (mounted) Toasts.displayToast(AppTexts.linkCopied);
    } catch (_) {
      if (mounted) Toasts.displayToast(AppTexts.episodeShareFailed);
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
              AppTexts.episodeShareCardTitle,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: FittedBox(
                child: RepaintBoundary(
                  key: _posterKey,
                  child: EpisodeSharePoster(
                    episode: widget.episode,
                    source: widget.source,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ShareAction(
                    icon: Icons.chat_rounded,
                    label: AppTexts.shareWhatsApp,
                    onTap: _busy ? null : _shareWhatsApp,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ShareAction(
                    icon: Icons.image_outlined,
                    label: AppTexts.shareImage,
                    onTap: _busy ? null : _shareImage,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ShareAction(
                    icon: Icons.link_rounded,
                    label: AppTexts.shareLink,
                    onTap: _busy ? null : _shareLink,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareAction extends StatelessWidget {
  const _ShareAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: HomePageTheme.inkPrimary,
        side: BorderSide(color: HomePageTheme.hairline),
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
