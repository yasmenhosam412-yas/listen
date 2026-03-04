import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:lottie/lottie.dart';
import '../../../../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';

class PodcastGridItem extends StatelessWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> allEpisodes;
  final Function(EpisodeModel podcast) onSelected;
  final EpisodeModel? podcastSelected;
  final List<String> favUUIDS;
  final bool? published;

  const PodcastGridItem({
    super.key,
    required this.podcast,
    required this.allEpisodes,
    required this.onSelected,
    required this.podcastSelected,
    required this.favUUIDS,
    this.published,
  });

  @override
  Widget build(BuildContext context) {
    final isFav = favUUIDS.contains(podcast.uuid);
    return GestureDetector(
      onTap: () {
        onSelected(podcast);
      },
      // onLongPress: (published == true)
      //     ? () {
      //         openRateAndReviewDialog(context, podcast);
      //       }
      //     : null,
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
                        child: Image.asset(
                          AppImages.noImage,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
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
                          (isFav) ? Icons.favorite : Icons.favorite_border,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            (allEpisodes.isNotEmpty) ? Divider(height: 1) : SizedBox.shrink(),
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
                : SizedBox.shrink(),
          ],
        ),
      ),
    );
  }

  void showEpisodesDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 40,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppTexts.allEpisodes2,
                        style: AppTextStyles.font14Black.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                          color: Colors.black87,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.black54),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Container(height: 1, color: Colors.grey[300]),
                SizedBox(
                  width: double.maxFinite,
                  height: 380,
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: allEpisodes.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.82,
                        ),
                    itemBuilder: (context, index) {
                      final episode = allEpisodes[index];
                      final hasTitle = episode.title.trim().isNotEmpty;

                      return GestureDetector(
                        onTap: () {
                          onSelected(episode);
                          Navigator.pop(context);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 6,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: hasTitle ? 7 : 10,
                                  child: CachedNetworkImage(
                                    imageUrl: episode.imageUrl,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorWidget: (context, url, error) => Container(
                                      color: Colors.grey.shade300,
                                      width: 28,
                                      height: 28,
                                      child: Image.asset(
                                        AppImages.noImage,
                                      ),
                                    ),
                                    placeholder: (context, url) => Center(
                                      child: Lottie.asset(AppImages.loading),
                                    ),
                                  ),
                                ),
                                if (hasTitle)
                                  Expanded(
                                    flex: 3,
                                    child: Container(
                                      color: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        episode.title,
                                        style: AppTextStyles.font14Black
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                              color: Colors.black87,
                                            ),
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16, top: 8),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 12,
                      ),
                      elevation: 4,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      AppTexts.close,
                      style: AppTextStyles.font14Black.copyWith(
                        fontSize: 16,
                        color: Colors.white,
                      ),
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

  // void openRateAndReviewDialog(BuildContext context, EpisodeModel podcast) {
  //   final TextEditingController reviewController = TextEditingController();
  //   double rating = 0.0;
  //
  //   showModalBottomSheet(
  //     context: context,
  //     isScrollControlled: true,
  //     backgroundColor: Colors.white,
  //     shape: const RoundedRectangleBorder(
  //       borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
  //     ),
  //     builder: (context) {
  //       return StatefulBuilder(
  //         builder: (context, setState) {
  //           return Padding(
  //             padding: EdgeInsets.only(
  //               bottom: MediaQuery.of(context).viewInsets.bottom,
  //               left: 16,
  //               right: 16,
  //               top: 20,
  //             ),
  //             child: Column(
  //               mainAxisSize: MainAxisSize.min,
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 Center(
  //                   child: Container(
  //                     width: 50,
  //                     height: 5,
  //                     decoration: BoxDecoration(
  //                       color: Colors.grey[300],
  //                       borderRadius: BorderRadius.circular(5),
  //                     ),
  //                   ),
  //                 ),
  //                 const SizedBox(height: 16),
  //
  //                 Center(
  //                   child: Text(
  //                     AppTexts.rateAndReview,
  //                     style: AppTextStyles.font16Black,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 6),
  //                 Center(
  //                   child: Text(
  //                     AppTexts.shareThoughts.replaceFirst("{}", podcast.title),
  //                     style: AppTextStyles.font14Black,
  //                     textAlign: TextAlign.center,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 20),
  //
  //                 Center(
  //                   child: Row(
  //                     mainAxisAlignment: MainAxisAlignment.center,
  //                     children: List.generate(5, (index) {
  //                       final starIndex = index + 1;
  //                       return IconButton(
  //                         onPressed: () =>
  //                             setState(() => rating = starIndex.toDouble()),
  //                         icon: Icon(
  //                           starIndex <= rating
  //                               ? Icons.star
  //                               : Icons.star_border,
  //                           color: AppColors.primary,
  //                           size: 32,
  //                         ),
  //                       );
  //                     }),
  //                   ),
  //                 ),
  //
  //                 const SizedBox(height: 10),
  //                 Text(
  //                   rating == 0
  //                       ? AppTexts.tapStarToRate
  //                       : AppTexts.youRatedThis.replaceFirst("{}", rating.toString()),
  //                   textAlign: TextAlign.center,
  //                   style: AppTextStyles.font14Black,
  //                 ),
  //                 const SizedBox(height: 20),
  //
  //                 TextField(
  //                   controller: reviewController,
  //                   maxLines: 4,
  //                   textInputAction: TextInputAction.newline,
  //                   style: AppTextStyles.font14Black,
  //                   decoration: InputDecoration(
  //                     hintText: AppTexts.writeReviewHint,
  //                     hintStyle: AppTextStyles.font14Black,
  //                     filled: true,
  //                     fillColor: Colors.grey.shade100,
  //                     border: OutlineInputBorder(
  //                       borderRadius: BorderRadius.circular(15),
  //                       borderSide: BorderSide.none,
  //                     ),
  //                   ),
  //                 ),
  //                 const SizedBox(height: 20),
  //
  //                 Row(
  //                   mainAxisAlignment: MainAxisAlignment.end,
  //                   children: [
  //                     TextButton(
  //                       onPressed: () => Navigator.pop(context),
  //                       style: TextButton.styleFrom(
  //                         foregroundColor: AppColors.primary,
  //                       ),
  //                       child: Text(AppTexts.cancel),
  //                     ),
  //                     const SizedBox(width: 10),
  //                     ElevatedButton.icon(
  //                       onPressed: () {
  //                         final review = reviewController.text.trim();
  //                         if (rating == 0) {
  //                           Toasts.displayToast(
  //                             AppTexts.selectRatingError,
  //                             backGround: AppColors.primary,
  //                           );
  //                           return;
  //                         }
  //                         if (review.isEmpty) {
  //                           Toasts.displayToast(
  //                             AppTexts.writeReviewError,
  //                             backGround: AppColors.primary,
  //                           );
  //                           return;
  //                         }
  //
  //                         context.read<PublishBloc>().add(
  //                           StaticsEvent(
  //                             userId: podcast.userId ?? "",
  //                             uuid: podcast.uuid,
  //                             field: "reviews",
  //                             userID: FirebaseAuth.instance.currentUser!.uid,
  //                             username: FirebaseAuth
  //                                 .instance
  //                                 .currentUser!
  //                                 .displayName,
  //                             rate: rating,
  //                             review: review,
  //                           ),
  //                         );
  //
  //                         Navigator.pop(context);
  //                         Toasts.displayToast(
  //                           AppTexts.feedbackThanks,
  //                           backGround: AppColors.primary,
  //                         );
  //                       },
  //                       icon: const Icon(
  //                         Icons.send,
  //                         size: 18,
  //                         color: Colors.white,
  //                       ),
  //                       label: Text(AppTexts.submit, style: AppTextStyles.font14White),
  //                       style: ElevatedButton.styleFrom(
  //                         backgroundColor: AppColors.primary,
  //                         shape: RoundedRectangleBorder(
  //                           borderRadius: BorderRadius.circular(15),
  //                         ),
  //                         padding: const EdgeInsets.symmetric(
  //                           horizontal: 20,
  //                           vertical: 10,
  //                         ),
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //                 const SizedBox(height: 20),
  //               ],
  //             ),
  //           );
  //         },
  //       );
  //     },
  //   );
  // }
}
