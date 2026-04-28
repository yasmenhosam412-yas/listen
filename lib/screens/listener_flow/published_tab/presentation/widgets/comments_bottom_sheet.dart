import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';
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
  static const int _maxReviewsToFetch = 100;

  final TextEditingController commentController = TextEditingController();
  double _selectedRating = 5.0;

  /// Episode-embedded reviews first, then merged with Firestore when the query completes.
  List<ReviewModel> _allReviews = [];

  @override
  void initState() {
    super.initState();
    _allReviews = List<ReviewModel>.from(widget.reviews);
    _applyUserReviewToFields(_allReviews);
    _loadAllReviewsFromFirestore();
  }

  void _applyUserReviewToFields(List<ReviewModel> reviews) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    final userReview = reviews.cast<ReviewModel?>().firstWhere(
      (r) => r?.userId == currentUser.uid,
      orElse: () => null,
    );
    if (userReview != null) {
      _selectedRating = userReview.rating;
      commentController.text = userReview.comment;
    }
  }

  /// Keeps episode-embedded reviews when Firestore returns nothing or only a subset (e.g. rules).
  List<ReviewModel> _mergeReviewSources(
    List<ReviewModel> fromEpisode,
    List<ReviewModel> fromServer,
  ) {
    final byUserId = <String, ReviewModel>{};
    String mergeKey(ReviewModel r) {
      final id = r.userId.trim();
      if (id.isNotEmpty) return id;
      return '__noid_${Object.hash(r.comment, r.username, r.rating)}';
    }

    for (final r in fromEpisode) {
      byUserId[mergeKey(r)] = r;
    }
    for (final r in fromServer) {
      final id = r.userId.trim();
      if (id.isNotEmpty) {
        byUserId[id] = r;
      } else {
        byUserId[mergeKey(r)] = r;
      }
    }
    return byUserId.values.toList();
  }

  Future<void> _loadAllReviewsFromFirestore() async {
    if (widget.uuid.isEmpty || widget.userId.isEmpty) {
      return;
    }
    try {
      final snap = await FirebaseFirestore.instance
          .collection('podcasts')
          .doc(widget.userId)
          .collection('episodes_published')
          .doc(widget.uuid)
          .collection('reviews')
          .limit(_maxReviewsToFetch)
          .get();

      final list = <ReviewModel>[];
      for (final d in snap.docs) {
        final map = Map<String, dynamic>.from(d.data());
        map['userId'] = (map['userId'] ?? d.id).toString();
        list.add(ReviewModel.fromMap(map));
      }

      if (!mounted) return;
      setState(() {
        _allReviews = _mergeReviewSources(widget.reviews, list);
        _applyUserReviewToFields(_allReviews);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _allReviews = List<ReviewModel>.from(widget.reviews);
        _applyUserReviewToFields(_allReviews);
      });
    }
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  /// Profile username, then Firebase display name / email — avoids saving "User".
  String _listenerDisplayName() {
    final profile = context.read<ProfileBloc>().state.userModel;
    final fromProfile = profile?.username.trim();
    if (fromProfile != null && fromProfile.isNotEmpty) {
      return fromProfile;
    }
    final cu = FirebaseAuth.instance.currentUser;
    final dn = cu?.displayName?.trim();
    if (dn != null && dn.isNotEmpty) return dn;
    final email = cu?.email?.trim();
    if (email != null && email.contains('@')) {
      final local = email.split('@').first.trim();
      if (local.isNotEmpty) return local;
    }
    if (email != null && email.isNotEmpty) return email;
    return 'Listener';
  }

  String _resolveReviewAuthorDisplay(ReviewModel review) {
    final cur = FirebaseAuth.instance.currentUser?.uid ?? '';
    final isMine = review.userId.isNotEmpty && review.userId == cur;
    final t = review.username.trim();
    if (isMine && (t.isEmpty || t.toLowerCase() == 'user')) {
      return _listenerDisplayName();
    }
    if (t.isNotEmpty) return t;
    return 'Anonymous';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;
    final safePad = MediaQuery.paddingOf(context);
    // Space above keyboard; keeps composer visible when typing.
    final maxSheetBody = (screenH - safePad.vertical - bottomInset - 24)
        .clamp(220.0, screenH * 0.94);

    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxSheetBody),
          child: Column(
            mainAxisSize: MainAxisSize.max,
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
                AppTexts.reviewsAndComments,
                style:
                    (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                        .copyWith(fontWeight: FontWeight.w900, fontSize: 20),
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
              Expanded(
                child: BlocBuilder<ProfileBloc, ProfileState>(
                  buildWhen: (ProfileState p, ProfileState c) =>
                      p.userModel?.username != c.userModel?.username ||
                      p.profileState != c.profileState,
                  builder: (context, _) {
                    return _allReviews.isEmpty
                        ?  Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40.0),
                              child: Text(
                                AppTexts.noReviewsYetPrompt,
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _allReviews.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                      final review = _allReviews[index];
                      final rating =
                          double.tryParse(review.rating.toString()) ?? 0.0;
                      final responderLabel =
                          (widget.responderName?.trim().isNotEmpty ?? false)
                              ? widget.responderName!.trim()
                              : 'Podcast';
                      final authorLabel = _resolveReviewAuthorDisplay(review);
                      final commentSenderName = authorLabel;
                      final trimmedAuthor = authorLabel.trim();
                      final initialLetter = trimmedAuthor.isEmpty
                          ? 'A'
                          : trimmedAuthor.substring(0, 1).toUpperCase();
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primary2.withValues(
                              alpha: 0.1,
                            ),
                            child: Text(
                              initialLetter,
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
                                      authorLabel,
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
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$responderLabel · replying to $commentSenderName',
                                          style: TextStyle(
                                            color: isDark
                                                ? Colors.white54
                                                : Colors.black54,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          review.talkerReply,
                                          style: TextStyle(
                                            color: isDark
                                                ? Colors.white70
                                                : Colors.black87,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                            },
                          );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: commentController,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      minLines: 1,
                      maxLines: 4,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: AppTexts.writeReviewHint,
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
                        Toasts.displayToast(AppTexts.pleaseLoginFirst);
                        return;
                      }

                      if (widget.uuid.isEmpty || widget.userId.isEmpty) {
                        Toasts.displayToast(AppTexts.invalidData);
                        return;
                      }

                      if (commentController.text.isEmpty) return;

                      final username = _listenerDisplayName();

                      context.read<PublishBloc>().add(
                        StaticsEvent(
                          userId: widget.userId,
                          uuid: widget.uuid,
                          field: "review",
                          username: username,
                          review: commentController.text,
                          userID: currentUser.uid,
                          rate: _selectedRating,
                          episode: widget.episode,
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
                      Toasts.displayToast(AppTexts.reviewSubmitted);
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
        ),
      ),
    );
  }
}
