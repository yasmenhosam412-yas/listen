import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';

class ShowWishlistIconButton extends StatefulWidget {
  const ShowWishlistIconButton({
    super.key,
    required this.series,
    this.onDark = false,
    this.glass = false,
  });

  final PodcastSeriesModel series;
  final bool onDark;
  final bool glass;

  @override
  State<ShowWishlistIconButton> createState() => _ShowWishlistIconButtonState();
}

class _ShowWishlistIconButtonState extends State<ShowWishlistIconButton> {
  @override
  void initState() {
    super.initState();
    ShowWishlistStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ShowWishlistItem>>(
      valueListenable: ShowWishlistStore.instance.items,
      builder: (context, _, _) {
        final saved = ShowWishlistStore.instance.containsSeries(widget.series);
        final color = widget.onDark || widget.glass
            ? Colors.white
            : HomePageTheme.inkPrimary;
        final icon = Icon(
          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          color: saved ? AppColors.primary : color,
        );
        if (widget.glass) {
          return IconButton(
            tooltip:
                saved ? AppTexts.wishlistSavedAction : AppTexts.wishlistSave,
            onPressed: () => toggleShowWishlist(context, widget.series),
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Icon(
                saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                size: 18,
                color: saved ? AppColors.primary : Colors.white,
              ),
            ),
          );
        }
        return IconButton(
          tooltip: saved ? AppTexts.wishlistSavedAction : AppTexts.wishlistSave,
          onPressed: () => toggleShowWishlist(context, widget.series),
          icon: icon,
        );
      },
    );
  }
}

class ShowWishlistMiniButton extends StatefulWidget {
  const ShowWishlistMiniButton({super.key, required this.series});

  final PodcastSeriesModel series;

  @override
  State<ShowWishlistMiniButton> createState() => _ShowWishlistMiniButtonState();
}

class _ShowWishlistMiniButtonState extends State<ShowWishlistMiniButton> {
  @override
  void initState() {
    super.initState();
    ShowWishlistStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ShowWishlistItem>>(
      valueListenable: ShowWishlistStore.instance.items,
      builder: (context, _, _) {
        final saved = ShowWishlistStore.instance.containsSeries(widget.series);
        return GestureDetector(
          onTap: () => toggleShowWishlist(context, widget.series),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.38),
              shape: BoxShape.circle,
              border: Border.all(
                color: saved
                    ? AppColors.primary.withValues(alpha: 0.7)
                    : Colors.white.withValues(alpha: 0.18),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(
                saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: saved ? AppColors.primary : Colors.white,
                size: 16,
              ),
            ),
          ),
        );
      },
    );
  }
}

class ShowWishlistActionButton extends StatefulWidget {
  const ShowWishlistActionButton({super.key, required this.series});

  final PodcastSeriesModel series;

  @override
  State<ShowWishlistActionButton> createState() =>
      _ShowWishlistActionButtonState();
}

class _ShowWishlistActionButtonState extends State<ShowWishlistActionButton> {
  @override
  void initState() {
    super.initState();
    ShowWishlistStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ShowWishlistItem>>(
      valueListenable: ShowWishlistStore.instance.items,
      builder: (context, _, _) {
        final saved = ShowWishlistStore.instance.containsSeries(widget.series);
        return Material(
          color: saved
              ? AppColors.primary.withValues(alpha: 0.12)
              : HomePageTheme.canvas,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => toggleShowWishlist(context, widget.series),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: saved ? AppColors.primary : HomePageTheme.hairline,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 18,
                    color: saved ? AppColors.primary2 : HomePageTheme.inkPrimary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      saved
                          ? AppTexts.wishlistSavedAction
                          : AppTexts.wishlistSave,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: saved
                            ? AppColors.primary2
                            : HomePageTheme.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> toggleShowWishlist(
  BuildContext context,
  PodcastSeriesModel series,
) async {
  HapticFeedback.selectionClick();
  final saved = await ShowWishlistStore.instance.toggle(series);
  if (!context.mounted) return;
  Toasts.displayToast(
    saved ? AppTexts.wishlistSaved : AppTexts.wishlistRemoved,
  );
}
