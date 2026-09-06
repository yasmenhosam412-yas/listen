import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:path_provider/path_provider.dart';

Future<File?> pickArticleImage() async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 85,
  );
  if (picked == null) return null;
  try {
    final bytes = await picked.readAsBytes();
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/article_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  } catch (_) {
    return File(picked.path);
  }
}

class ArticleCover extends StatelessWidget {
  const ArticleCover({
    super.key,
    required this.url,
    this.height = 180,
    this.borderRadius,
  });

  final String url;
  final double height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final imageUrl = NetworkImageUrlOptimizer.optimize(
      url.trim(),
      NetworkImagePreset.player,
    );
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, __) => ColoredBox(
          color: HomePageTheme.surfaceMuted,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
        ),
        errorWidget: (_, __, ___) => ColoredBox(
          color: HomePageTheme.surfaceMuted,
          child: Icon(
            Icons.broken_image_outlined,
            color: HomePageTheme.inkMuted,
          ),
        ),
      ),
    );
  }
}

class ArticleImageField extends StatelessWidget {
  const ArticleImageField({
    super.key,
    this.file,
    this.imageUrl = '',
    required this.onPick,
    this.onRemove,
    this.enabled = true,
    this.height = 180,
  });

  final File? file;
  final String imageUrl;
  final VoidCallback onPick;
  final VoidCallback? onRemove;
  final bool enabled;
  final double height;

  bool get _hasImage =>
      file != null || imageUrl.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: enabled ? onPick : null,
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              height: height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: HomePageTheme.hairline),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _preview(),
              ),
            ),
          ),
        ),
        if (_hasImage) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: enabled ? onPick : null,
                icon: const Icon(Icons.photo_outlined, size: 18),
                label: Text(AppTexts.articleChangeImage),
              ),
              if (onRemove != null)
                TextButton.icon(
                  onPressed: enabled ? onRemove : null,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(AppTexts.articleRemoveImage),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _preview() {
    if (file != null) {
      return Image.file(file!, fit: BoxFit.cover, width: double.infinity);
    }
    if (imageUrl.trim().isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: NetworkImageUrlOptimizer.optimize(
          imageUrl.trim(),
          NetworkImagePreset.player,
        ),
        fit: BoxFit.cover,
        width: double.infinity,
        placeholder: (_, __) => ColoredBox(
          color: HomePageTheme.surfaceMuted,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
        ),
        errorWidget: (_, __, ___) => _empty(),
      );
    }
    return _empty();
  }

  Widget _empty() {
    return ColoredBox(
      color: HomePageTheme.canvas,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 28,
            color: HomePageTheme.inkMuted,
          ),
          const SizedBox(height: 8),
          Text(
            AppTexts.articleAddImage,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
