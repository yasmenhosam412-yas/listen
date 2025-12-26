// import 'dart:async';
//
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:liste/core/utils/paddings.dart';
// import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
// import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
//
// import '../../../../../core/global/audio_player.dart';
// import '../../../../../core/global/podcast_cache_manager.dart';
// import '../../../../../core/utils/app_colors.dart';
// import '../../../../../core/utils/app_text_styles.dart';
// import '../../../../../core/utils/app_texts.dart';
// import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
// import '../../../user_fav_tab/presentation/controller/fav_state.dart';
// import '../../../user_home_tab/presentation/controller/home_bloc.dart';
// import '../../../user_home_tab/presentation/controller/home_event.dart';
// import '../../../user_home_tab/presentation/screens/podcast_item.dart';
// import '../manager/publish_bloc.dart';
// import '../manager/publish_state.dart';
//
// class PublishedTab extends StatefulWidget {
//   final Function(EpisodeModel episode, int progress) onSelectNew;
//   final Function(EpisodeModel episode, int progress) onComplete;
//
//   const PublishedTab({
//     super.key,
//     required this.onSelectNew,
//     required this.onComplete,
//   });
//
//   @override
//   State<PublishedTab> createState() => _PublishedTabState();
// }
//
// class _PublishedTabState extends State<PublishedTab> {
//   bool isPlaying = false;
//   Timer? _progressSaveTimer;
//
//   EpisodeModel? selectedPodcast;
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: BlocBuilder<PublishBloc, PublishState>(
//         builder: (context, state) {
//           return (state.publishedEpisodes.isNotEmpty)
//               ? Padding(
//                   padding: const EdgeInsets.all(AppPadding.small),
//                   child: GridView.builder(
//                     itemCount: state.publishedEpisodes.length,
//                     gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//                       crossAxisCount: 2,
//                       childAspectRatio: 0.72,
//                       crossAxisSpacing: 12,
//                       mainAxisSpacing: 12,
//                     ),
//                     itemBuilder: (context, index) {
//                       final item = state.publishedEpisodes[index];
//                       return BlocBuilder<FavBloc, FavState>(
//                         builder: (context, state) {
//                           return PodcastGridItem(
//                             published: true,
//                             podcastSelected: EpisodeModel(
//                               uuid: item.uuid,
//                               title: item.title,
//                               description: item.desc,
//                               audioUrl: item.audioUrl,
//                               imageUrl: item.imageUrl,
//                             ),
//                             allEpisodes: [],
//                             favUUIDS: state.favListUUIDS,
//                             onSelected: (podcast) {
//                               _onPodcastSelected(
//                                 EpisodeModel(
//                                   uuid: item.uuid,
//                                   title: item.title,
//                                   description: item.desc,
//                                   audioUrl: item.audioUrl,
//                                   imageUrl: item.imageUrl,
//                                   source: "Published",
//                                   userId: item.userId,
//                                 ),
//                               );
//
//                               context.read<PublishBloc>().add(
//                                 StaticsEvent(
//                                   userId: item.userId,
//                                   uuid: item.uuid,
//                                   field: "viewers",
//                                 ),
//                               );
//                             },
//                             podcast: EpisodeModel(
//                               uuid: item.uuid,
//                               title: item.title,
//                               description: item.desc,
//                               audioUrl: item.audioUrl,
//                               imageUrl: item.imageUrl,
//                               source: "Published",
//                               userId: item.userId,
//                             ),
//                           );
//                         },
//                       );
//                     },
//                   ),
//                 )
//               : Center(
//                   child: Text(
//                     AppTexts.no_podcasts,
//                     style: AppTextStyles.font16Black,
//                   ),
//                 );
//         },
//       ),
//     );
//   }
//
//   Future<void> _onPodcastSelected(EpisodeModel podcast) async {
//     _progressSaveTimer?.cancel();
//     final cache = PodcastCacheManager();
//     final homeBloc = context.read<HomeBloc>();
//
//     if (selectedPodcast == podcast) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).hideCurrentSnackBar();
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           backgroundColor: AppColors.primary,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(12),
//           ),
//           content: Row(
//             children: [
//               const Icon(Icons.info_outline, color: Colors.white),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   AppTexts.alreadyPlaying,
//                   style: AppTextStyles.font14White.copyWith(fontSize: 12),
//                 ),
//               ),
//             ],
//           ),
//           duration: const Duration(seconds: 3),
//         ),
//       );
//       return;
//     } else {
//       await GlobalAudioPlayer.instance.setUrl(podcast.audioUrl);
//       final savedProgress = await cache.getProgress(podcast.uuid);
//
//       if (savedProgress != null) {
//         await GlobalAudioPlayer.instance.seek(savedProgress);
//       }
//
//       GlobalAudioPlayer.instance.play();
//       setState(() {
//         selectedPodcast = podcast;
//         isPlaying = true;
//       });
//
//       widget.onSelectNew(podcast, 0);
//
//       _startProgressTimer(podcast, cache);
//     }
//
//     final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
//     if (userId.isNotEmpty) {
//       final position = await GlobalAudioPlayer.instance.getPosition();
//       homeBloc.add(
//         SaveLastListenEvent(
//           episodeModel: podcast,
//           uid: userId,
//           progress: position,
//         ),
//       );
//     }
//   }
//
//   void _startProgressTimer(EpisodeModel podcast, PodcastCacheManager cache) {
//     _progressSaveTimer?.cancel();
//     _progressSaveTimer = Timer.periodic(const Duration(seconds: 5), (
//       timer,
//     ) async {
//       final position = await GlobalAudioPlayer.instance.getPosition();
//       await cache.saveProgress(podcast.uuid, position);
//     });
//   }
// }
