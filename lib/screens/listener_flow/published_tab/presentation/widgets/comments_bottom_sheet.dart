import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class CommentsBottomSheet extends StatefulWidget {
  final String uuid;
  final String userId;
  final List<ReviewModel> reviews;
  final EpisodeModel? episode;
  final String? responderName;

  const CommentsBottomSheet({
    super.key,
    required this.uuid,
    required this.userId,
    required this.reviews,
    this.episode,
    this.responderName,
  });

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final TextEditingController commentController = TextEditingController();
  double _selectedRating = 5.0;

  @override
  void initState() {
    super.initState();
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      final userReview = widget.reviews.cast<ReviewModel?>().firstWhere(
        (r) => r?.userId == currentUser.uid,
        orElse: () => null,
      );
      if (userReview != null) {
        _selectedRating = userReview.rating;
        commentController.text = userReview.comment;
      }
    }
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, bottomInset + 24),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Reviews & Comments",
            style:
                (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                    .copyWith(fontWeight: FontWeight.w900, fontSize: 20),
          ),
          const SizedBox(height: 16),
          // Rating Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              return GestureDetector(
                onTap: () => setState(() => _selectedRating = index + 1.0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Icon(
                    index < _selectedRating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: Colors.amber,
                    size: 32,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.4,
              ),
              child: widget.reviews.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40.0),
                        child: Text(
                          "No reviews yet. Be the first to rate!",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: widget.reviews.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final review = widget.reviews[index];
                        double rating =
                            double.tryParse(review.rating.toString()) ?? 0.0;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.primary2.withOpacity(
                                0.1,
                              ),
                              child: Text(
                                (review.username.isNotEmpty
                                        ? review.username[0]
                                        : "U")
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.primary2,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        review.username.isEmpty
                                            ? "Anonymous"
                                            : review.username,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                      ),
                                      Row(
                                        children: List.generate(5, (starIndex) {
                                          return Icon(
                                            starIndex < rating
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            color: Colors.amber,
                                            size: 12,
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    review.comment,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.grey.shade700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (review.talkerReply.trim().isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary2.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        "${(widget.responderName?.trim().isNotEmpty ?? false) ? widget.responderName!.trim() : 'Podcast'} reply: ${review.talkerReply}",
                                        style: TextStyle(
                                          color: isDark ? Colors.white70 : Colors.black87,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: commentController,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black),
                  decoration: InputDecoration(
                    hintText: "Share your thoughts...",
                    hintStyle: TextStyle(
                      color: isDark ? Colors.white38 : Colors.grey,
                    ),
                    filled: true,
                    fillColor: isDark
                        ? theme.colorScheme.surface
                        : Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: isDark
                          ? BorderSide(color: theme.dividerColor)
                          : BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filled(
                onPressed: () {
                  final currentUser = FirebaseAuth.instance.currentUser;

                  if (currentUser == null) {
                    Toasts.displayToast("You must login first");
                    return;
                  }

                  if (widget.uuid.isEmpty || widget.userId.isEmpty) {
                    Toasts.displayToast("Invalid data");
                    return;
                  }

                  if (commentController.text.isEmpty) return;

                  final profileState = context.read<ProfileBloc>().state;
                  final username = profileState.userModel?.username ?? "User";

                  context.read<PublishBloc>().add(
                    StaticsEvent(
                      userId: widget.userId,
                      uuid: widget.uuid,
                      field: "review",
                      username: username,
                      review: commentController.text,
                      userID: currentUser.uid,
                      rate: _selectedRating,
                      episode: widget.episode, // Added
                    ),
                  );

                  Navigator.pop(
                    context,
                    ReviewModel(
                      userId: currentUser.uid,
                      username: username,
                      rating: _selectedRating,
                      comment: commentController.text,
                    ),
                  );
                  Toasts.displayToast("Review submitted!");
                },
                icon: const Icon(Icons.send_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
