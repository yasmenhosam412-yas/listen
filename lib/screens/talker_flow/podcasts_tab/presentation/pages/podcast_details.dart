import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import '../../../../../core/utils/enums.dart';
import '../../../home_tab/data/models/podcast_episode_publish.dart';

class PodcastDetails extends StatefulWidget {
  final PodcastEpisodePublishModel podcastDetailsModel;

  const PodcastDetails({super.key, required this.podcastDetailsModel});

  @override
  State<PodcastDetails> createState() => _PodcastDetailsState();
}

class _PodcastDetailsState extends State<PodcastDetails> {
  late PodcastEpisodePublishModel currentModel;

  @override
  void initState() {
    super.initState();
    currentModel = widget.podcastDetailsModel;
  }

  void togglePlaying(bool isPlaying) {
    if (isPlaying) {
      audioHandler.pause();
    } else {
      final currentItem = audioHandler.mediaItem.value;
      if (currentItem?.id == currentModel.audioUrl) {
        audioHandler.play();
      } else {
        audioHandler.updateMediaItem(
          MediaItem(
            id: currentModel.audioUrl,
            title: currentModel.title,
            artUri: Uri.parse(currentModel.imageUrl),
            displayDescription: currentModel.desc,
            extras: {
              'uuid': currentModel.uuid,
              'userId': currentModel.userId,
            },
          ),
        ).then((_) => audioHandler.play());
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
      backgroundColor: Colors.white,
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
                  style: AppTextStyles.font16Black.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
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
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            )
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
                        child: (newImage == null && currentModel.imageUrl.isEmpty)
                            ? const Icon(Icons.add_a_photo_rounded, size: 40)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.primary2,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              color: Colors.white, size: 20),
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
                    backgroundColor: AppColors.primary2,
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

                              final updatedModel = PodcastEpisodePublishModel(
                                imageUrl: imageUrl,
                                title: titleController.text,
                                desc: descController.text,
                                audioUrl: currentModel.audioUrl,
                                userId: currentModel.userId,
                                uuid: currentModel.uuid,
                                category: currentModel.category,
                                reviewsCount: currentModel.reviewsCount,
                                viewers: currentModel.viewers,
                                completions: currentModel.completions,
                                reviewMdoel: currentModel.reviewMdoel,
                                likes: currentModel.likes,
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
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: Text(
          AppTexts.podcastDetails,
          style: AppTextStyles.font16Black.copyWith(fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _showEditEpisodeDialog,
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary2.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.edit_rounded, color: AppColors.primary2, size: 20),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeroSection(),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMainInfoCard(),
                  const SizedBox(height: 24),
                  _buildStatsRow(),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppTexts.userReviews,
                        style: AppTextStyles.font16Black.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              currentModel.reviewsCount.toString(),
                              style: const TextStyle(
                                color: Colors.amber,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (currentModel.reviewMdoel.isEmpty)
                    _buildNoReviews()
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      itemCount: currentModel.reviewMdoel.length,
                      physics: const NeverScrollableScrollPhysics(),
                      separatorBuilder: (context, index) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final item = currentModel.reviewMdoel[index];
                        return _buildReviewItem(
                          username: item.username,
                          rating: double.tryParse(item.rating.toString()) ?? 0.0,
                          comment: item.comment,
                        );
                      },
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection() {
    return StreamBuilder<PlaybackState>(
      stream: audioHandler.playbackState,
      builder: (context, snapshot) {
        final playbackState = snapshot.data;
        final isPlaying = playbackState?.playing ?? false;
        final mediaItem = audioHandler.mediaItem.value;
        final isCurrentItem = mediaItem?.id == currentModel.audioUrl;
        final actualPlaying = isPlaying && isCurrentItem;

        return Stack(
          alignment: Alignment.center,
          children: [
            Hero(
              tag: currentModel.uuid,
              child: Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: CachedNetworkImageProvider(currentModel.imageUrl),
                    fit: BoxFit.cover,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.1),
                        Colors.black.withOpacity(0.6),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: () => togglePlaying(actualPlaying),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                ),
                child: Icon(
                  actualPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 60,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMainInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary2.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              currentModel.category.displayName.toUpperCase(),
              style: AppTextStyles.font14Black.copyWith(
                color: AppColors.primary2,
                fontSize: 10,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            currentModel.title,
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            currentModel.desc,
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.grey.shade600,
              height: 1.6,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            Icons.bolt_rounded,
            currentModel.completions.toString(),
            AppTexts.completions,
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            Icons.remove_red_eye_rounded,
            currentModel.viewers.toString(),
            AppTexts.views,
            AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            Icons.favorite_rounded,
            currentModel.likes.toString(),
            "Likes",
            Colors.pink,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.font16Black.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.grey.shade500,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem({
    required String username,
    required double rating,
    required String comment,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary2.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  username.isNotEmpty ? username[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppColors.primary2,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: AppTextStyles.font14Black.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (index) => Icon(
                          index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: Colors.amber,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            comment,
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.grey.shade700,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoReviews() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200, style: BorderStyle.none),
      ),
      child: Column(
        children: [
          Icon(Icons.rate_review_outlined, color: Colors.grey.shade300, size: 48),
          const SizedBox(height: 12),
          Text(
            "No reviews yet",
            style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
