import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import '../../../../../core/utils/enums.dart';
import '../../../home_tab/data/models/podcast_episode_publish.dart';
import '../../data/models/review_model.dart';

class PodcastDetails extends StatefulWidget {
  final PodcastEpisodePublishModel podcastDetailsModel;

  const PodcastDetails({super.key, required this.podcastDetailsModel});

  @override
  State<PodcastDetails> createState() => _PodcastDetailsState();
}

class _PodcastDetailsState extends State<PodcastDetails> {
  late PodcastEpisodePublishModel currentModel;
  final Set<String> _likedReviewKeys = <String>{};
  final Map<String, int> _reviewLikesCount = <String, int>{};
  List<ReviewModel> _displayReviews = <ReviewModel>[];
  bool _isLoadingReviews = false;

  @override
  void initState() {
    super.initState();
    currentModel = widget.podcastDetailsModel;
    _displayReviews = List<ReviewModel>.from(currentModel.reviewMdoel);
    _loadReviews();
    _loadReviewInteractions();
  }

  String _reviewKey(ReviewModel review) {
    return '${review.userId}::${review.rating.toStringAsFixed(1)}::${review.comment.hashCode}';
  }

  Future<void> _loadReviewInteractions() async {
    final viewerUid = FirebaseAuth.instance.currentUser?.uid;
    if (viewerUid == null ||
        currentModel.userId.isEmpty ||
        currentModel.uuid.isEmpty) {
      return;
    }
    try {
      final episodeRef = FirebaseFirestore.instance
          .collection("podcasts")
          .doc(currentModel.userId)
          .collection("episodes_published")
          .doc(currentModel.uuid);

      final snaps = await Future.wait([
        episodeRef.get(),
        episodeRef.collection("interactions").doc(viewerUid).get(),
      ]);
      final episodeData = snaps[0].data() ?? <String, dynamic>{};
      final interactionData = snaps[1].data() ?? <String, dynamic>{};

      final rawCounts = episodeData["review_likes_counts"];
      final rawLikedKeys = interactionData["review_liked_keys"];

      final parsedCounts = <String, int>{};
      if (rawCounts is Map) {
        rawCounts.forEach((key, value) {
          parsedCounts[key.toString()] = (value as num?)?.toInt() ?? 0;
        });
      }

      final parsedLiked = <String>{};
      if (rawLikedKeys is List) {
        for (final e in rawLikedKeys) {
          parsedLiked.add(e.toString());
        }
      }

      if (!mounted) return;
      setState(() {
        _reviewLikesCount
          ..clear()
          ..addAll(parsedCounts);
        _likedReviewKeys
          ..clear()
          ..addAll(parsedLiked);
      });
    } catch (_) {}
  }

  Future<void> _loadReviews() async {
    if (currentModel.userId.isEmpty || currentModel.uuid.isEmpty) return;
    setState(() => _isLoadingReviews = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection("podcasts")
          .doc(currentModel.userId)
          .collection("episodes_published")
          .doc(currentModel.uuid)
          .collection("reviews")
          .get();

      final fromServer = snap.docs
          .map((d) => ReviewModel.fromMap(d.data()))
          .toList();

      if (!mounted) return;
      setState(() {
        _displayReviews = fromServer;
        _isLoadingReviews = false;
        currentModel = currentModel.copyWith(reviewMdoel: fromServer);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingReviews = false);
    }
  }

  Future<void> _toggleReviewLike(ReviewModel review) async {
    final viewerUid = FirebaseAuth.instance.currentUser?.uid;
    if (viewerUid == null ||
        currentModel.userId.isEmpty ||
        currentModel.uuid.isEmpty) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final key = _reviewKey(review);
    final currentlyLiked = _likedReviewKeys.contains(key);
    final delta = currentlyLiked ? -1 : 1;

    setState(() {
      if (currentlyLiked) {
        _likedReviewKeys.remove(key);
      } else {
        _likedReviewKeys.add(key);
      }
      final next = (_reviewLikesCount[key] ?? 0) + delta;
      _reviewLikesCount[key] = next < 0 ? 0 : next;
    });

    try {
      final episodeRef = FirebaseFirestore.instance
          .collection("podcasts")
          .doc(currentModel.userId)
          .collection("episodes_published")
          .doc(currentModel.uuid);
      final userInteractionRef = episodeRef
          .collection("interactions")
          .doc(viewerUid);

      final updateMap = <String, dynamic>{
        "review_likes_counts.$key": FieldValue.increment(delta),
      };
      final userMap = <String, dynamic>{
        "review_liked_keys": currentlyLiked
            ? FieldValue.arrayRemove([key])
            : FieldValue.arrayUnion([key]),
      };

      await Future.wait([
        episodeRef.set(updateMap, SetOptions(merge: true)),
        userInteractionRef.set(userMap, SetOptions(merge: true)),
      ]);
    } catch (_) {
      setState(() {
        if (currentlyLiked) {
          _likedReviewKeys.add(key);
        } else {
          _likedReviewKeys.remove(key);
        }
        final rollback = (_reviewLikesCount[key] ?? 0) - delta;
        _reviewLikesCount[key] = rollback < 0 ? 0 : rollback;
      });
      Toasts.displayToast(AppTexts.failedToUpdateReviewLike);
    }
  }

  Future<void> _replyToReview(ReviewModel review, String replyText) async {
    final text = replyText.trim();
    if (text.isEmpty) return;
    if (currentModel.userId.isEmpty || currentModel.uuid.isEmpty) return;
    try {
      final reviewRef = FirebaseFirestore.instance
          .collection("podcasts")
          .doc(currentModel.userId)
          .collection("episodes_published")
          .doc(currentModel.uuid)
          .collection("reviews")
          .doc(review.userId);

      await reviewRef.set({
        "talkerReply": text,
        "replyAt": DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));

      if (review.userId.isNotEmpty &&
          review.userId != FirebaseAuth.instance.currentUser?.uid) {
        unawaited(
          NotificationService().notifyEpisodeInteraction(
            kind: 'reply',
            recipientId: review.userId,
            publisherId: currentModel.userId,
            episodeId: currentModel.uuid,
            title: AppTexts.notificationNewReplyTitle,
            body: AppTexts.reviewReplyNotificationBody(
              currentModel.title.trim().isEmpty
                  ? 'episode'
                  : currentModel.title.trim(),
            ),
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _displayReviews = _displayReviews
            .map(
              (r) => r.userId == review.userId
                  ? ReviewModel(
                      comment: r.comment,
                      rating: r.rating,
                      userId: r.userId,
                      username: r.username,
                      talkerReply: text,
                      replyAtMs: DateTime.now().millisecondsSinceEpoch,
                    )
                  : r,
            )
            .toList();
      });

      Toasts.displayToast(AppTexts.replySent);
    } catch (_) {
      Toasts.displayToast(AppTexts.failedToSendReply);
    }
  }

  void _showReplyBottomSheet(ReviewModel review) {
    final controller = TextEditingController(text: review.talkerReply);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppTexts.replyToReview,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: AppTexts.writeYourReplyHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HomePageTheme.inkPrimary,
                    foregroundColor: HomePageTheme.canvas,
                  ),
                  onPressed: () async {
                    await _replyToReview(review, controller.text);
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  },
                  child: Text(AppTexts.sendReply),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _stripHtmlTags(String htmlText) {
    RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlText.replaceAll(exp, '').trim();
  }

  void togglePlaying(PodcastEpisodePublishModel model, bool isPlaying) {
    if (isPlaying) {
      audioHandler.pause();
    } else {
      final currentItem = audioHandler.mediaItem.value;
      if (currentItem?.id == model.mediaUrl) {
        audioHandler.play();
      } else {
        audioHandler
            .updateMediaItem(
              MediaItem(
                id: model.mediaUrl,
                title: model.title,
                artUri: Uri.parse(model.imageUrl),
                displayDescription: _stripHtmlTags(model.desc),
                extras: {'uuid': model.uuid, 'userId': model.userId},
              ),
            )
            .then((_) => audioHandler.play());
      }
    }
  }

  void _showEditEpisodeDialog() {
    final titleController = TextEditingController(text: currentModel.title);
    final descController = TextEditingController(text: currentModel.desc);
    File? newImage;
    bool isUpdating = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  AppTexts.editPodcast,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: isUpdating
                      ? null
                      : () async {
                          final picker = ImagePicker();
                          final pickedFile = await picker.pickImage(
                            source: ImageSource.gallery,
                          );
                          if (pickedFile != null) {
                            setDialogState(
                              () => newImage = File(pickedFile.path),
                            );
                          }
                        },
                  child: Stack(
                    children: [
                      Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                          color: Colors.grey.shade200,
                          image: newImage != null
                              ? DecorationImage(
                                  image: FileImage(newImage!),
                                  fit: BoxFit.cover,
                                )
                              : DecorationImage(
                                  image: CachedNetworkImageProvider(
                                    currentModel.imageUrl,
                                  ),
                                  fit: BoxFit.cover,
                                ),
                        ),
                        child:
                            (newImage == null && currentModel.imageUrl.isEmpty)
                            ? const Icon(Icons.add_a_photo_rounded, size: 40)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: HomePageTheme.inkPrimary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt_rounded,
                            color: HomePageTheme.canvas,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: titleController,
                  hintText: AppTexts.title,
                  enabled: !isUpdating,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: descController,
                  hintText: AppTexts.description,
                  maxLines: 4,
                  enabled: !isUpdating,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: CustomElevatedButton(
                    backgroundColor: HomePageTheme.inkPrimary,
                    textColor: HomePageTheme.canvas,
                    text: isUpdating ? AppTexts.loading : AppTexts.saveChanges,
                    onPressed: isUpdating
                        ? null
                        : () async {
                            setDialogState(() => isUpdating = true);
                            try {
                              String imageUrl = currentModel.imageUrl;
                              if (newImage != null) {
                                imageUrl = await CloudinaryService.uploadImage(
                                  newImage!.path,
                                );
                              }

                              final updatedModel = currentModel.copyWith(
                                imageUrl: imageUrl,
                                title: titleController.text,
                                desc: descController.text,
                              );

                              if (!context.mounted) return;
                              context.read<PodcastBloc>().add(
                                UpdatePublishEpisodeTalkerEvent(updatedModel),
                              );

                              setState(() {
                                currentModel = updatedModel;
                              });
                              Navigator.pop(context);
                            } catch (e) {
                              setDialogState(() => isUpdating = false);
                              Toasts.displayToast(AppTexts.error);
                            }
                          },
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
      backgroundColor: HomePageTheme.canvas,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: HomePageTheme.canvas,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: HomePageTheme.inkPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (currentModel.contentType != ContentType.rss &&
              !currentModel.isFromRss)
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                color: HomePageTheme.inkPrimary,
              ),
              onPressed: _showEditEpisodeDialog,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildStats(),
            _buildDescription(),
            ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                child: Text(
                  "Reviews",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
              ),
              if (_isLoadingReviews)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                )
              else if (_displayReviews.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    AppTexts.noReviewsYet,
                    style: TextStyle(
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: _displayReviews.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final review = _displayReviews[index];
                    final key = _reviewKey(review);
                    final liked = _likedReviewKeys.contains(key);
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: HomePageTheme.surface,
                        borderRadius: BorderRadius.circular(
                          HomePageTheme.radiusLg,
                        ),
                        border: Border.all(color: HomePageTheme.hairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: HomePageTheme.surfaceMuted,
                                child: Text(
                                  review.username.isNotEmpty
                                      ? review.username[0].toUpperCase()
                                      : 'A',
                                  style: TextStyle(
                                    color: HomePageTheme.inkPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      review.username,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: HomePageTheme.inkPrimary,
                                      ),
                                    ),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (i) => Icon(
                                          Icons.star_rounded,
                                          size: 16,
                                          color: i < review.rating
                                              ? Colors.orange
                                              : Colors.grey.shade300,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (review.comment.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              review.comment,
                              style: TextStyle(
                                color: HomePageTheme.inkMuted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => _toggleReviewLike(review),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          liked
                                              ? Icons.favorite_rounded
                                              : Icons.favorite_border_rounded,
                                          size: 18,
                                          color: liked
                                              ? Colors.red
                                              : Colors.grey,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => _showReplyBottomSheet(review),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.reply_rounded,
                                          size: 18,
                                          color: HomePageTheme.inkPrimary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "Reply",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: HomePageTheme.inkPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (review.talkerReply.trim().isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: HomePageTheme.surfaceMuted,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  AppTexts.talkerReplyPrefix(
                                    review.talkerReply,
                                  ),
                                  style: TextStyle(
                                    color: HomePageTheme.inkPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    );
                  },
                ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: HomePageTheme.heroShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: CachedNetworkImage(
                      imageUrl: currentModel.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => ColoredBox(
                        color: HomePageTheme.surfaceMuted,
                      ),
                      errorWidget: (context, url, error) => ColoredBox(
                        color: HomePageTheme.surfaceMuted,
                        child: Icon(
                          Icons.mic_rounded,
                          size: 50,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                if (currentModel.contentType != ContentType.rss &&
                    !currentModel.isFromRss)
                  StreamBuilder<PlaybackState>(
                    stream: audioHandler.playbackState,
                    builder: (context, snapshot) {
                      final playing = snapshot.data?.playing ?? false;
                      final mediaItem = audioHandler.mediaItem.value;
                      final isThisItem = mediaItem?.id == currentModel.mediaUrl;
                      final isActuallyPlaying = playing && isThisItem;

                      return GestureDetector(
                        onTap: () =>
                            togglePlaying(currentModel, isActuallyPlaying),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: HomePageTheme.inkPrimary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isActuallyPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: HomePageTheme.canvas,
                            size: 40,
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            currentModel.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: HomePageTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              currentModel.categoryName.trim().isNotEmpty
                  ? currentModel.categoryName.trim()
                  : currentModel.category.name.toUpperCase(),
              style: TextStyle(
                color: HomePageTheme.inkPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        runSpacing: 16,
        spacing: 50,
        children: [
          _buildStatItem(
            Icons.remove_red_eye_rounded,
            currentModel.stats.listenersCount.toString(),
            AppTexts.views,
          ),
          _buildStatItem(
            Icons.comment_outlined,
            currentModel.stats.commentsCount.toString(),
            AppTexts.comments,
          ),
          _buildStatItem(
            Icons.star_outline_rounded,
            currentModel.stats.reviewsCount.toString(),
            AppTexts.reviews,
          ),
          _buildStatItem(
            Icons.favorite_rounded,
            currentModel.stats.likesCount.toString(),
            AppTexts.likes,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: HomePageTheme.inkMuted, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: HomePageTheme.inkMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildDescription() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.description,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            currentModel.desc,
            style: TextStyle(
              height: 1.6,
              color: HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
