import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:lottie/lottie.dart';
import '../../../../../core/utils/toasts.dart';
import '../../../../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../published_tab/presentation/manager/publish_bloc.dart';
import '../../../published_tab/presentation/manager/publish_event.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';

class PodcastGridItem extends StatelessWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> allEpisodes;
  final Function(EpisodeModel podcast) onSelected;
  final EpisodeModel? podcastSelected;
  final List<String> favUUIDS;
  final bool? published;
  final double? avgRating;

  const PodcastGridItem({
    super.key,
    required this.podcast,
    required this.allEpisodes,
    required this.onSelected,
    required this.podcastSelected,
    required this.favUUIDS,
    this.published,
    this.avgRating,
  });

  @override
  Widget build(BuildContext context) {
    final isFav = favUUIDS.contains(podcast.uuid);
    return GestureDetector(
      onTap: () {
        onSelected(podcast);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isFav
              ? Border.all(color: AppColors.redBlood, width: 2)
              : Border.all(color: AppColors.primary2, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: const Radius.circular(14),
                      bottom: (allEpisodes.isEmpty)
                          ? const Radius.circular(14)
                          : const Radius.circular(0),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: podcast.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 500,
                      placeholder: (context, url) =>
                          Center(child: Lottie.asset(AppImages.loading)),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey.shade300,
                        width: 28,
                        height: 28,
                        child: Image.asset(AppImages.noImage),
                      ),
                    ),
                  ),
                  (published == true)
                      ? Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary2.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "${avgRating ?? 0}",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.star, color: Colors.amber, size: 16),
                              ],
                            ),
                          ),
                        )
                      : Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () {
                              context.read<FavBloc>().add(
                                ToggleFavEvent(
                                  episode: podcast,
                                  podcastSerisec: allEpisodes,
                                ),
                              );
                            },
                            child: Container(
                              padding: EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                (isFav)
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                        ),
                ],
              ),
            ),
            Divider(height: 1),
            (allEpisodes.isNotEmpty)
                ? InkWell(
                    onTap: () => showEpisodesDialog(context),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppTexts.allEpisodes,
                            style: AppTextStyles.font14Black.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary2,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: AppColors.primary2,
                          ),
                        ],
                      ),
                    ),
                  )
                : InkWell(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppTexts.noEpsiodesYet,
                            style: AppTextStyles.font14Black.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  void showEpisodesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SizedBox(
            width: MediaQuery.sizeOf(context).height * 0.4,
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Text(
                        AppTexts.allEpisodes2,
                        style: AppTextStyles.font14Black.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1),

                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    physics: const BouncingScrollPhysics(),
                    itemCount: allEpisodes.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.75,
                        ),
                    itemBuilder: (context, index) {
                      final episode = allEpisodes[index];

                      return GestureDetector(
                        onTap: () {
                          onSelected(episode);
                          Navigator.pop(context);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              children: [
                                CachedNetworkImage(
                                  imageUrl: episode.imageUrl,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Center(
                                    child: Lottie.asset(AppImages.loading),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Image.asset(
                                        AppImages.noImage,
                                        fit: BoxFit.cover,
                                      ),
                                ),

                                /// Gradient for text
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withOpacity(.7),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    child: Text(
                                      episode.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),

                                (published == true)
                                    ? Positioned(
                                        top: 8,
                                        right: 8,
                                        child: InkWell(
                                          onTap: () {
                                            openRateAndReviewDialog(
                                              context,
                                              episode,
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(
                                                .6,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: const Icon(
                                              Icons.star,
                                              color: Colors.amber,
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                      )
                                    : SizedBox.shrink(),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(14),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      minimumSize: const Size(double.infinity, 45),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      AppTexts.close,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void openRateAndReviewDialog(BuildContext context, EpisodeModel podcast) {
    final TextEditingController reviewController = TextEditingController();
    double rating = 0.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Center(
                    child: Text(
                      AppTexts.rateAndReview,
                      style: AppTextStyles.font16Black,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      AppTexts.shareThoughts.replaceFirst("{}", podcast.title),
                      style: AppTextStyles.font14Black,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starIndex = index + 1;
                        return IconButton(
                          onPressed: () =>
                              setState(() => rating = starIndex.toDouble()),
                          icon: Icon(
                            starIndex <= rating
                                ? Icons.star
                                : Icons.star_border,
                            color: AppColors.primary,
                            size: 32,
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 10),
                  Text(
                    rating == 0
                        ? AppTexts.tapStarToRate
                        : AppTexts.youRatedThis.replaceFirst(
                            "{}",
                            rating.toString(),
                          ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.font14Black,
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: reviewController,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    style: AppTextStyles.font14Black,
                    decoration: InputDecoration(
                      hintText: AppTexts.writeReviewHint,
                      hintStyle: AppTextStyles.font14Black,
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                        child: Text(AppTexts.cancel),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () {
                          final review = reviewController.text.trim();
                          if (rating == 0) {
                            Toasts.displayToast(
                              AppTexts.selectRatingError,
                              backGround: AppColors.primary,
                            );
                            return;
                          }
                          if (review.isEmpty) {
                            Toasts.displayToast(
                              AppTexts.writeReviewError,
                              backGround: AppColors.primary,
                            );
                            return;
                          }

                          context.read<PublishBloc>().add(
                            StaticsEvent(
                              userId: podcast.userId ?? "",
                              uuid: podcast.uuid,
                              field: "reviews",
                              userID: FirebaseAuth.instance.currentUser!.uid,
                              username: FirebaseAuth
                                  .instance
                                  .currentUser!
                                  .displayName,
                              rate: rating,
                              review: review,
                            ),
                          );

                          Navigator.pop(context);
                          Toasts.displayToast(
                            AppTexts.feedbackThanks,
                            backGround: AppColors.primary,
                          );
                        },
                        icon: const Icon(
                          Icons.send,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: Text(
                          AppTexts.submit,
                          style: AppTextStyles.font14White,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
