// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:liste/core/utils/app_colors.dart';
// import 'package:liste/core/utils/app_text_styles.dart';
// import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
// import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
// import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
// import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
//
// class YoutubeEpisodeItem extends StatefulWidget {
//   final EpisodeModel ep;
//   final List<EpisodeModel> allEpisodes;
//   final Function(EpisodeModel) onLike;
//   final Function(EpisodeModel) onComment;
//
//   const YoutubeEpisodeItem({
//     super.key,
//     required this.ep,
//     required this.allEpisodes,
//     required this.onLike,
//     required this.onComment,
//   });
//
//   @override
//   State<YoutubeEpisodeItem> createState() => _YoutubeEpisodeItemState();
// }
//
// class _YoutubeEpisodeItemState extends State<YoutubeEpisodeItem> {
//   late YoutubePlayerController _controller;
//
//   @override
//   void initState() {
//     super.initState();
//     final videoId = YoutubePlayer.convertUrlToId(widget.ep.mediaUrl);
//     _controller = YoutubePlayerController(
//       initialVideoId: videoId ?? '',
//       flags: const YoutubePlayerFlags(autoPlay: false, mute: false),
//     );
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 24),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(24),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 15,
//             offset: const Offset(0, 8),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           ClipRRect(
//             borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
//             child: YoutubePlayer(
//               controller: _controller,
//               showVideoProgressIndicator: true,
//               progressIndicatorColor: AppColors.primary2,
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(16.0),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   children: [
//                     Expanded(
//                       child: Text(
//                         widget.ep.title,
//                         style: AppTextStyles.font16Black.copyWith(
//                           fontWeight: FontWeight.w900,
//                           fontSize: 16,
//                         ),
//                         maxLines: 2,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                     ),
//                     _buildBookmarkButton(),
//                   ],
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   widget.ep.description,
//                   style: TextStyle(
//                     color: Colors.grey.shade600,
//                     fontSize: 13,
//                     height: 1.3,
//                   ),
//                   maxLines: 2,
//                   overflow: TextOverflow.ellipsis,
//                 ),
//                 const SizedBox(height: 16),
//                 Row(
//                   children: [
//                     _ActionLink(
//                       icon: Icons.favorite_rounded,
//                       label: "Like",
//                       onTap: () => widget.onLike(widget.ep),
//                     ),
//                     const SizedBox(width: 16),
//                     _ActionLink(
//                       icon: Icons.chat_bubble_rounded,
//                       label: "Comment",
//                       onTap: () => widget.onComment(widget.ep),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildBookmarkButton() {
//     return BlocBuilder<FavBloc, FavState>(
//       builder: (context, state) {
//         bool isFaved = state.favListUUIDS.contains(widget.ep.uuid);
//         return IconButton(
//           onPressed: () {
//             context.read<FavBloc>().add(
//                   ToggleFavEvent(
//                     episode: widget.ep,
//                     podcastSerisec: widget.allEpisodes,
//                   ),
//                 );
//           },
//           icon: Icon(
//             isFaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
//             color: isFaved ? AppColors.primary2 : Colors.grey.shade400,
//             size: 24,
//           ),
//         );
//       },
//     );
//   }
// }
//
// class _ActionLink extends StatelessWidget {
//   final IconData icon;
//   final String label;
//   final VoidCallback onTap;
//
//   const _ActionLink({
//     required this.icon,
//     required this.label,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return InkWell(
//       onTap: onTap,
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(icon, size: 16, color: Colors.grey.shade400),
//           const SizedBox(width: 4),
//           Text(
//             label,
//             style: TextStyle(
//               fontSize: 12,
//               color: Colors.grey.shade600,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
