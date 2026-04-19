// import 'package:flutter/material.dart';
// import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
// import 'package:liste/core/utils/app_colors.dart';
//
// import '../../../../../core/utils/enums.dart';
//
// class VideoOverlay extends StatelessWidget {
//   final EpisodeModel? activeVideoEpisode;
//   final VoidCallback onClose;
//   final VoidCallback onLike;
//   final VoidCallback onComment;
//
//   const VideoOverlay({
//     super.key,
//     required this.activeVideoEpisode,
//     required this.onClose,
//     required this.onLike,
//     required this.onComment,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       color: Colors.black,
//       child: SafeArea(
//         child: Column(
//           children: [
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               child: Row(
//                 children: [
//                   IconButton(
//                     icon: const Icon(Icons.close_rounded, color: Colors.white),
//                     onPressed: onClose,
//                   ),
//                   Expanded(
//                     child: Text(
//                       activeVideoEpisode?.title ?? "Video Player",
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.w900,
//                         fontSize: 16,
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             Expanded(
//               child: Center(
//                 child: activeVideoEpisode?.contentType == ContentType.youtube
//                     ? (youtubeController != null
//                         ? YoutubePlayer(
//                             controller: youtubeController!,
//                             showVideoProgressIndicator: true,
//                             progressIndicatorColor: AppColors.primary2,
//                           )
//                         : const CircularProgressIndicator(color: AppColors.primary2))
//                     : (chewieController != null
//                         ? Chewie(controller: chewieController!)
//                         : const CircularProgressIndicator(color: AppColors.primary2)),
//               ),
//             ),
//             _buildVideoActions(),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildVideoActions() {
//     return Padding(
//       padding: const EdgeInsets.all(24.0),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceAround,
//         children: [
//           _buildActionItem(
//             Icons.favorite_rounded,
//             "Like",
//             color: Colors.white,
//             onTap: onLike,
//           ),
//           _buildActionItem(
//             Icons.comment_rounded,
//             "Comment",
//             color: Colors.white,
//             onTap: onComment,
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildActionItem(
//     IconData icon,
//     String label, {
//     required Color color,
//     VoidCallback? onTap,
//   }) {
//     return InkWell(
//       onTap: onTap,
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(icon, color: color, size: 28),
//           const SizedBox(height: 6),
//           Text(
//             label,
//             style: TextStyle(
//               color: color,
//               fontSize: 12,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
