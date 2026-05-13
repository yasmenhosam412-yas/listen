// Active implementation: see `../podcast_item.dart` (`PodcastGridItem` + episodes dialog).
//
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:liste/core/utils/paddings.dart';
// import '../../../../../../core/utils/app_colors.dart';
// import '../../../../../../core/utils/app_text_styles.dart';
// import '../../../../../../core/utils/app_texts.dart';
// import '../../../../user_fav_tab/presentation/controller/fav_bloc.dart';
// import '../../../../user_fav_tab/presentation/controller/fav_event.dart';
// import '../../../data/models/popular_content_model.dart';
//
// class PodcastListItem extends StatelessWidget {
//   final EpisodeModel podcast;
//   final List<EpisodeModel> allEpisodes;
//   final Function(EpisodeModel podcast) onSelected;
//   final EpisodeModel? podcastSelected;
//   final List<String> favUUIDS;
//   final bool showEpisodesDialog;
//
//   const PodcastListItem({
//     super.key,
//     required this.podcast,
//     required this.allEpisodes,
//     required this.onSelected,
//     required this.favUUIDS,
//     this.podcastSelected,
//     this.showEpisodesDialog = true,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final isFav = favUUIDS.contains(podcast.uuid);
//
//     return GestureDetector(
//       onTap: () {
//         onSelected(podcast);
//         if (showEpisodesDialog && allEpisodes.isNotEmpty) {
//           _showEpisodesDialog(context);
//         }
//       },
//       onDoubleTap: () {
//         context.read<FavBloc>().add(
//           ToggleFavEvent(episode: podcast, podcastSerisec: allEpisodes),
//         );
//       },
//       child: Container(
//         margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(20),
//           border: isFav
//               ? Border.all(color: AppColors.redBlood, width: 2)
//               : null,
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.1),
//               blurRadius: 12,
//               offset: const Offset(0, 6),
//             ),
//           ],
//         ),
//         child: Column(
//           children: [
//             Align(
//               alignment: AlignmentGeometry.topCenter,
//               child: ClipRRect(
//                 borderRadius: BorderRadius.only(topLeft : Radius.circular(AppPadding.small),topRight: Radius.circular(AppPadding.small)),
//                 child: CachedNetworkImage(
//                   imageUrl: podcast.imageUrl,
//                   width: 135,
//                   fit: BoxFit.cover,
//                   placeholder: (context, url) =>
//                       const Center(child: CircularProgressIndicator()),
//                   errorWidget: (context, url, error) => Container(
//                     width: 120,
//                     height: 120,
//                     color: Colors.grey[300],
//                     child: const Icon(
//                       Icons.broken_image,
//                       size: 40,
//                       color: Colors.grey,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//
//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 12,
//                   vertical: 8,
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       podcast.title,
//                       style: AppTextStyles.font16Black.copyWith(
//                         fontWeight: FontWeight.bold,
//                         fontSize: 15,
//                       ),
//                       maxLines: 2,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     const SizedBox(height: 6),
//                     Text(
//                       podcast.description,
//                       style: AppTextStyles.font14Black.copyWith(
//                         color: Colors.grey[700],
//                       ),
//                       maxLines: 3,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     const Spacer(),
//                     if (allEpisodes.isNotEmpty)
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Text(
//                             "${allEpisodes.length} Episodes",
//                             style: AppTextStyles.font14Black.copyWith(
//                               color: AppColors.primary2,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                           if (isFav)
//                             const Icon(
//                               Icons.favorite,
//                               color: Colors.redAccent,
//                               size: 20,
//                             ),
//                         ],
//                       ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   void _showEpisodesDialog(BuildContext context) {
//     showDialog(
//       context: context,
//       builder: (context) {
//         return AlertDialog(
//           title: Text(AppTexts.allEpisodes, style: AppTextStyles.font16Black),
//           content: SizedBox(
//             width: double.maxFinite,
//             height: 350,
//             child: ListView.separated(
//               itemCount: allEpisodes.length,
//               separatorBuilder: (_, __) => const Divider(),
//               itemBuilder: (context, index) {
//                 final episode = allEpisodes[index];
//                 return ListTile(
//                   leading: ClipRRect(
//                     borderRadius: BorderRadius.circular(10),
//                     child: CachedNetworkImage(
//                       imageUrl: episode.imageUrl,
//                       width: 50,
//                       height: 50,
//                       fit: BoxFit.cover,
//                       placeholder: (context, url) =>
//                           const Center(child: CircularProgressIndicator()),
//                       errorWidget: (context, url, error) => Container(
//                         color: Colors.grey[300],
//                         child: const Icon(Icons.broken_image),
//                       ),
//                     ),
//                   ),
//                   title: Text(
//                     episode.title,
//                     style: AppTextStyles.font14Black.copyWith(
//                       fontWeight: FontWeight.w600,
//                     ),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   subtitle: Text(
//                     episode.description,
//                     style: AppTextStyles.font14Black.copyWith(
//                       color: Colors.grey[700],
//                     ),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   onTap: () {
//                     onSelected(episode);
//                     Navigator.pop(context);
//                   },
//                 );
//               },
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text("Close"),
//             ),
//           ],
//         );
//       },
//     );
//   }
// }
