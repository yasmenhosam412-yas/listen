import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/following/following_store.dart';
import 'package:liste/screens/listener_flow/following/following_topic_sync.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';

class FollowActionButton extends StatefulWidget {
  const FollowActionButton({super.key, required this.series});

  final PodcastSeriesModel series;

  @override
  State<FollowActionButton> createState() => _FollowActionButtonState();
}

class _FollowActionButtonState extends State<FollowActionButton> {
  @override
  void initState() {
    super.initState();
    FollowingStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    if (!FollowingTopicSync.isFollowablePublisher(widget.series.userId)) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<List<ShowWishlistItem>>(
      valueListenable: FollowingStore.instance.items,
      builder: (context, _, _) {
        final following = FollowingStore.instance.containsSeries(widget.series);
        return Material(
          color: following
              ? AppColors.amber.withValues(alpha: 0.16)
              : HomePageTheme.canvas,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => toggleFollowChannel(context, widget.series),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: following
                      ? AppColors.amberTwo
                      : HomePageTheme.hairline,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    following
                        ? Icons.person_rounded
                        : Icons.person_add_alt_1_rounded,
                    size: 18,
                    color: following
                        ? AppColors.amberTwo
                        : HomePageTheme.inkPrimary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      following
                          ? AppTexts.followingAction
                          : AppTexts.followAction,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: following
                            ? AppColors.amberTwo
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

class FollowIconButton extends StatefulWidget {
  const FollowIconButton({super.key, required this.series, this.glass = false});

  final PodcastSeriesModel series;
  final bool glass;

  @override
  State<FollowIconButton> createState() => _FollowIconButtonState();
}

class _FollowIconButtonState extends State<FollowIconButton> {
  @override
  void initState() {
    super.initState();
    FollowingStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    if (!FollowingTopicSync.isFollowablePublisher(widget.series.userId)) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<List<ShowWishlistItem>>(
      valueListenable: FollowingStore.instance.items,
      builder: (context, _, _) {
        final following = FollowingStore.instance.containsSeries(widget.series);
        final icon = Icon(
          following ? Icons.person_rounded : Icons.person_add_alt_1_rounded,
          size: 18,
          color: following ? AppColors.amberTwo : Colors.black,
        );
        return IconButton(
          tooltip: following ? AppTexts.followingAction : AppTexts.followAction,
          onPressed: () => toggleFollowChannel(context, widget.series),
          icon: widget.glass
              ? Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: icon,
                )
              : icon,
        );
      },
    );
  }
}

Future<void> toggleFollowChannel(
  BuildContext context,
  PodcastSeriesModel series,
) async {
  HapticFeedback.selectionClick();
  final followed = await FollowingStore.instance.toggle(series);
  if (!context.mounted) return;
  if (!FollowingTopicSync.isFollowablePublisher(series.userId)) {
    Toasts.displayToast(AppTexts.followOnlyTalkers);
    return;
  }
  Toasts.displayToast(followed ? AppTexts.followAdded : AppTexts.followRemoved);
  if (followed) {
    final creatorId = (series.userId ?? '').trim();
    if (creatorId.isNotEmpty) {
      unawaited(
        NotificationService().notifyCreatorNewFollower(
          creatorUserId: creatorId,
          channelName: series.name,
        ),
      );
    }
  }
}
