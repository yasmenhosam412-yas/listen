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
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                Text(AppTexts.editPodcast, style: AppTextStyles.font16Black),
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
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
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
                        ? const Icon(Icons.add_a_photo)
                        : null,
                  ),
                ),
                CustomTextField(
                  controller: titleController,
                  hintText: AppTexts.title,
                  enabled: !isUpdating,
                ),
                CustomTextField(
                  controller: descController,
                  hintText: AppTexts.description,
                  maxLines: 3,
                  enabled: !isUpdating,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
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
                const SizedBox(height: 16),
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text(AppTexts.podcastDetails, style: AppTextStyles.font16Black),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _showEditEpisodeDialog,
            icon: const Icon(Icons.edit, color: AppColors.primary2),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppPadding.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StreamBuilder<PlaybackState>(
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppPadding.small),
                      child: CachedNetworkImage(
                        imageUrl: currentModel.imageUrl,
                        fit: BoxFit.cover,
                        height: 250,
                        width: double.infinity,
                        placeholder: (context, _) =>
                            Container(color: Colors.grey[200]),
                      ),
                    ),
                    Container(
                      height: 250,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppPadding.small),
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.4),
                            Colors.transparent,
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => togglePlaying(actualPlaying),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Icon(
                          actualPlaying ? Icons.pause_circle : Icons.play_circle,
                          size: 70,
                          color: AppColors.primary2,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppPadding.large),
            Container(
              padding: const EdgeInsets.all(AppPadding.medium),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppPadding.medium),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentModel.category.displayName.toUpperCase(),
                    style: AppTextStyles.font14Black.copyWith(
                      color: AppColors.primary2,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppPadding.small),
                  Text(
                    currentModel.title,
                    style: AppTextStyles.font16Black.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: AppPadding.small),
                  Text(
                    currentModel.desc,
                    style: AppTextStyles.font14Black.copyWith(
                      color: AppColors.grey,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppPadding.large),
            Container(
              padding: const EdgeInsets.symmetric(
                vertical: AppPadding.medium,
                horizontal: AppPadding.small,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppPadding.medium),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStatItem(
                    icon: Icons.headphones,
                    label: AppTexts.completions,
                    value: currentModel.completions.toString(),
                    color: AppColors.primary2,
                  ),
                  _buildStatItem(
                    icon: Icons.visibility,
                    label: AppTexts.views,
                    value: currentModel.viewers.toString(),
                    color: Colors.blueAccent,
                  ),
                  _buildStatItem(
                    icon: Icons.favorite,
                    label: AppTexts.reviews,
                    value: currentModel.reviewsCount.toString(),
                    color: Colors.redAccent,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppPadding.large),
            Text(
              AppTexts.userReviews,
              style: AppTextStyles.font16Black.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppPadding.medium),
            ListView.builder(
              shrinkWrap: true,
              itemCount: currentModel.reviewMdoel.length,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final item = currentModel.reviewMdoel[index];
                return _buildReviewItem(
                  username: item.username,
                  rating: double.tryParse(item.rating.toString()) ?? 0.0,
                  comment: item.comment,
                );
              },
            ),
            const SizedBox(height: AppPadding.medium),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.font16Black.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.font14Black.copyWith(color: AppColors.grey),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildReviewItem({
    required String username,
    required double rating,
    required String comment,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppPadding.small),
      padding: const EdgeInsets.all(AppPadding.medium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppPadding.medium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary2.withValues(alpha: 0.2),
                child: Text(
                  username[0].toUpperCase(),
                  style: const TextStyle(color: Colors.black),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                username,
                style: AppTextStyles.font14Black.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Row(
                children: List.generate(
                  5,
                  (index) => Icon(
                    index < rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            comment,
            style: AppTextStyles.font14Black.copyWith(color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}
