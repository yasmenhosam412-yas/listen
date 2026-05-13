import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

class ChannelInfo extends StatefulWidget {
  final PodcastSeriesModel series;
  final int? episodeCount;

  const ChannelInfo({super.key, required this.series, this.episodeCount});

  @override
  State<ChannelInfo> createState() => _ChannelInfoState();
}

class _ChannelInfoState extends State<ChannelInfo> {
  bool isSubscribed = false;
  bool _isSubscribing = false;

  @override
  void initState() {
    super.initState();
    _checkSubscriptionStatus();
  }

  void _checkSubscriptionStatus() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .collection("subscriptions")
          .doc(widget.series.uuid)
          .get();
      if (mounted) {
        setState(() {
          isSubscribed = doc.exists;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    int totalListeners = 0;
    int totalLikes = 0;
    for (var ep in widget.series.episodes) {
      totalListeners += ep.stats.listenersCount;
      totalLikes += ep.stats.likesCount;
    }

    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.series.name,
                      style:
                          (isDark
                                  ? AppTextStyles.font14White
                                  : AppTextStyles.font16Black)
                              .copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.series.genres.join(' • '),
                      style: TextStyle(
                        color: AppColors.primary2.withValues(alpha: .8),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _buildRatingBadge(),
            ],
          ),
          const SizedBox(height: 20),
          _buildChannelStats(totalListeners, totalLikes),
          const SizedBox(height: 16),
          Text(
            widget.series.description,
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.grey.shade700,
              height: 1.5,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          _buildChannelActions(),
        ],
      ),
    );
  }

  Widget _buildChannelStats(int listeners, int likes) {
    final episodesCount =
        widget.episodeCount ??
        widget.series.episodes
            .where((e) => e.contentType != ContentType.rss)
            .length;
    return Row(
      children: [
        _buildMiniStat(Icons.mic_rounded, "$episodesCount Ep"),
        _buildDivider(),
        _buildMiniStat(Icons.remove_red_eye_rounded, "$listeners Views"),
        _buildDivider(),
        _buildMiniStat(Icons.favorite_rounded, "$likes Likes"),
      ],
    );
  }

  Widget _buildMiniStat(IconData icon, String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: isDark ? Colors.white70 : Colors.grey.shade600,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.grey.shade600,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        width: 4,
        height: 4,
        decoration: BoxDecoration(
          color: isDark ? Colors.white24 : Colors.grey.shade300,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildRatingBadge() {
    return GestureDetector(
      onTap: _showRatingDialog,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha:0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
            const SizedBox(width: 4),
            Text(
              widget.series.avgRating.toStringAsFixed(1),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  void _showRatingDialog() {
    double selectedRating = 0;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppTexts.rateChannel),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RatingBar.builder(
              initialRating: 0,
              minRating: 1,
              direction: Axis.horizontal,
              allowHalfRating: true,
              itemCount: 5,
              itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
              itemBuilder: (context, _) =>
                  const Icon(Icons.star_rounded, color: Colors.amber),
              onRatingUpdate: (rating) {
                selectedRating = rating;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppTexts.cancel),
          ),
          TextButton(
            onPressed: () {
              if (selectedRating > 0) {
                context.read<PublishBloc>().add(
                  StaticsEvent(
                    userId: widget.series.userId ?? widget.series.uuid,
                    uuid: widget.series.uuid,
                    field: "channel_rate",
                    rate: selectedRating,
                    userID: FirebaseAuth.instance.currentUser?.uid,
                  ),
                );
                Navigator.pop(context);
                Toasts.displayToast(AppTexts.ratingSubmitted);
              }
            },
            child: Text(AppTexts.submit),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelActions() {
    return Row(
      children: [
        Expanded(
          child: _buildMainActionButton(
            _isSubscribing
                ? Icons.sync_rounded
                : (isSubscribed
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded),
            _isSubscribing
                ? AppTexts.processing
                : (isSubscribed ? AppTexts.subscribed : AppTexts.subscribe),
            isPrimary: !isSubscribed,
            isBusy: _isSubscribing,
            onTap: _isSubscribing
                ? null
                : () async {
                    final uid = FirebaseAuth.instance.currentUser?.uid;
                    if (uid == null) {
                      Toasts.displayToast(AppTexts.pleaseLoginFirst);
                      return;
                    }

                    setState(() => _isSubscribing = true);

                    final publisherId =
                        widget.series.userId ?? widget.series.uuid;
                    final topic = "podcast_$publisherId";
                    final subscriptionRef = FirebaseFirestore.instance
                        .collection("users")
                        .doc(uid)
                        .collection("subscriptions")
                        .doc(widget.series.uuid);

                    try {
                      if (isSubscribed) {
                        await subscriptionRef.delete();
                        if (!mounted) return;
                        setState(() {
                          isSubscribed = false;
                          _isSubscribing = false;
                        });
                        Toasts.displayToast(
                          AppTexts.unsubscribedFromNotifications,
                        );
                        unawaited(
                          FirebaseMessaging.instance
                              .unsubscribeFromTopic(topic)
                              .catchError((Object e) {
                                if (mounted) {
                                  Toasts.displayToast(
                                    AppTexts.toastErrorWithMessage(
                                      e.toString(),
                                    ),
                                  );
                                }
                              }),
                        );
                      } else {
                        await subscriptionRef.set({
                          'subscribedAt': FieldValue.serverTimestamp(),
                        });
                        if (!mounted) return;
                        setState(() {
                          isSubscribed = true;
                          _isSubscribing = false;
                        });
                        Toasts.displayToast(
                          AppTexts.subscribedToNotifications,
                        );
                        unawaited(
                          FirebaseMessaging.instance
                              .subscribeToTopic(topic)
                              .catchError((Object e) {
                                if (mounted) {
                                  Toasts.displayToast(
                                    AppTexts.toastErrorWithMessage(
                                      e.toString(),
                                    ),
                                  );
                                }
                              }),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        setState(() => _isSubscribing = false);
                        Toasts.displayToast(
                          AppTexts.toastErrorWithMessage(e.toString()),
                        );
                      }
                    }
                  },
          ),
        ),
        const SizedBox(width: 12),
        _buildMainActionButton(
          Icons.star_outline_rounded,
          AppTexts.rate,
          isPrimary: false,
          onTap: _showRatingDialog,
        ),
      ],
    );
  }

  Widget _buildMainActionButton(
    IconData icon,
    String label, {
    bool isPrimary = true,
    VoidCallback? onTap,
    bool isBusy = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: isBusy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary
            ? AppColors.primary2
            : (isDark ? Colors.grey.shade800 : Colors.grey.shade100),
        foregroundColor: isPrimary
            ? Colors.white
            : (isDark ? Colors.white : Colors.black87),
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
