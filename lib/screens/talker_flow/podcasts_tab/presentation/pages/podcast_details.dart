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
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import '../../../../../core/utils/enums.dart';
import '../../../home_tab/data/models/podcast_episode_publish.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

class PodcastDetails extends StatefulWidget {
  final PodcastEpisodePublishModel podcastDetailsModel;

  const PodcastDetails({super.key, required this.podcastDetailsModel});

  @override
  State<PodcastDetails> createState() => _PodcastDetailsState();
}

class _PodcastDetailsState extends State<PodcastDetails> {
  late PodcastEpisodePublishModel currentModel;
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  YoutubePlayerController? _youtubeController;
  bool _isVideoInitialized = false;

  @override
  void initState() {
    super.initState();
    currentModel = widget.podcastDetailsModel;
    if (currentModel.contentType == ContentType.video) {
      _initializeVideo();
    } else if (currentModel.contentType == ContentType.youtube) {
      _initializeYoutube();
    }
  }

  Future<void> _initializeVideo() async {
    _videoPlayerController = VideoPlayerController.networkUrl(
      Uri.parse(currentModel.mediaUrl),
    );

    try {
      await _videoPlayerController!.initialize();
      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController!,
        autoPlay: false,
        looping: false,
        aspectRatio: _videoPlayerController!.value.aspectRatio,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.primary2,
          handleColor: AppColors.primary2,
          backgroundColor: Colors.grey,
          bufferedColor: Colors.white.withValues(alpha: 0.3),
        ),
        placeholder: Container(color: Colors.black),
        autoInitialize: true,
      );
      setState(() {
        _isVideoInitialized = true;
      });
    } catch (e) {
      debugPrint("Video initialization failed: $e");
    }
  }

  void _initializeYoutube() {
    final videoId = YoutubePlayer.convertUrlToId(currentModel.mediaUrl);
    if (videoId != null) {
      _youtubeController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
        ),
      );
      setState(() {
        _isVideoInitialized = true;
      });
    }
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    _youtubeController?.dispose();
    super.dispose();
  }

  void togglePlaying(bool isPlaying) {
    if (isPlaying) {
      audioHandler.pause();
    } else {
      final currentItem = audioHandler.mediaItem.value;
      if (currentItem?.id == currentModel.mediaUrl) {
        audioHandler.play();
      } else {
        audioHandler.updateMediaItem(
          MediaItem(
            id: currentModel.mediaUrl,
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
                              color: Colors.black.withValues(alpha: 0.1),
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
                                mediaUrl: currentModel.mediaUrl,
                                userId: currentModel.userId,
                                uuid: currentModel.uuid,
                                category: currentModel.category,
                                contentType: currentModel.contentType,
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
                color: AppColors.primary2.withValues(alpha: 0.1),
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
                          color: Colors.amber.withValues(alpha: 0.1),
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
    if (currentModel.contentType == ContentType.video) {
      return Container(
        height: 300,
        color: Colors.black,
        child: _isVideoInitialized && _chewieController != null
            ? Chewie(controller: _chewieController!)
            : const Center(child: CircularProgressIndicator(color: AppColors.primary2)),
      );
    }

    if (currentModel.contentType == ContentType.youtube) {
      return Container(
        height: 300,
        color: Colors.black,
        child: _isVideoInitialized && _youtubeController != null
            ? YoutubePlayer(
                controller: _youtubeController!,
                showVideoProgressIndicator: true,
                progressIndicatorColor: AppColors.primary2,
              )
            : const Center(child: CircularProgressIndicator(color: AppColors.primary2)),
      );
    }

    return StreamBuilder<PlaybackState>(
      stream: audioHandler.playbackState,
      builder: (context, snapshot) {
        final playbackState = snapshot.data;
        final isPlaying = playbackState?.playing ?? false;
        final mediaItem = audioHandler.mediaItem.value;
        final isCurrentItem = mediaItem?.id == currentModel.mediaUrl;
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
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.6),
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
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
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
    IconData typeIcon = Icons.mic_rounded;
    if (currentModel.contentType == ContentType.video) {
      typeIcon = Icons.videocam_rounded;
    } else if (currentModel.contentType == ContentType.youtube) {
      typeIcon = Icons.play_circle_filled;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary2.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  currentModel.category.name.toUpperCase(),
                  style: AppTextStyles.font14Black.copyWith(
                    color: AppColors.primary2,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
              Icon(
                typeIcon,
                color: currentModel.contentType == ContentType.youtube ? Colors.red : Colors.grey,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            currentModel.title,
            style: AppTextStyles.font16Black.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            currentModel.desc,
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.grey.shade600,
              height: 1.5,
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
            Icons.remove_red_eye_rounded,
            currentModel.viewers.toString(),
            AppTexts.views,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            Icons.check_circle_rounded,
            currentModel.completions.toString(),
            AppTexts.completions,
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            Icons.favorite_rounded,
            currentModel.likes.toString(),
            "Likes",
            Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.font16Black.copyWith(fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.grey.shade600,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoReviews() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Icon(Icons.rate_review_outlined, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            "No reviews yet",
            style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem({required String username, required double rating, required String comment}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                username,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Row(
                children: List.generate(5, (index) {
                  return Icon(
                    index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: Colors.amber,
                    size: 16,
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
