// import 'dart:async';
// import 'dart:math';
//
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:just_audio/just_audio.dart';
// import 'package:liste/screens/listener_flow/tab_cubit.dart';
// import '../controller/music_bloc.dart'
//     show MusicBloc, LoadPreviousEpisodesEvent;
//
// class AudioReelsPage extends StatefulWidget {
//   const AudioReelsPage({super.key});
//
//   @override
//   State<AudioReelsPage> createState() => _AudioReelsPageState();
// }
//
// class _AudioReelsPageState extends State<AudioReelsPage>
//     with SingleTickerProviderStateMixin {
//   final PageController _pageController = PageController();
//   final AudioPlayer _audioPlayer = AudioPlayer();
//   int _currentIndex = 0;
//
//   bool _showLike = false;
//   bool _isPaused = false;
//   late AnimationController _likeAnimationController;
//   late Animation<double> _likeAnimation;
//
//   // Audio waveform
//   List<double> _waveform = List.filled(20, 0);
//   Timer? _waveformTimer;
//   final Random _random = Random();
//
//   @override
//   void initState() {
//     super.initState();
//
//     // Load episodes
//     context.read<MusicBloc>().add(LoadPreviousEpisodesEvent());
//
//     // Like animation
//     _likeAnimationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 400),
//     );
//     _likeAnimation = Tween<double>(begin: 0.8, end: 1.5).animate(
//       CurvedAnimation(parent: _likeAnimationController, curve: Curves.easeOut),
//     );
//
//     // Listen to audio completion
//     _audioPlayer.playerStateStream.listen((state) {
//       if (state.processingState == ProcessingState.completed) {
//         _goToNextEpisode();
//       }
//     });
//
//     // Start with first episode if available
//     final tabState = context.read<TabCubit>().state;
//     final episodes = tabState.allEpisodes ?? [];
//     if (episodes.isNotEmpty) {
//       _playCurrent(tabState.currentIndex);
//     }
//
//     _pageController.addListener(_onPageChanged);
//   }
//
//   void _startWaveform() {
//     _waveformTimer?.cancel();
//     _waveformTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
//       setState(() {
//         for (int i = 0; i < _waveform.length; i++) {
//           _waveform[i] = _random.nextDouble();
//         }
//       });
//     });
//   }
//
//   void _stopWaveform() {
//     _waveformTimer?.cancel();
//     setState(() {
//       _waveform = List.filled(20, 0);
//     });
//   }
//
//   void _onPageChanged() {
//     final page = _pageController.page?.round() ?? 0;
//     if (page != _currentIndex) {
//       _pauseCurrent();
//       _currentIndex = page;
//       _playCurrent(page);
//
//       // Update cubit
//       final allEpisodes = context.read<TabCubit>().state.allEpisodes;
//       if (allEpisodes != null && allEpisodes.isNotEmpty) {
//         context.read<TabCubit>().changeTab(
//           page,
//           episode: allEpisodes[page],
//           allEpisodes: allEpisodes,
//         );
//       }
//     }
//   }
//
//   void _pauseCurrent() {
//     _audioPlayer.pause();
//     _stopWaveform();
//     setState(() => _isPaused = true);
//   }
//
//   void _playCurrent(int index) async {
//     final tabState = context.read<TabCubit>().state;
//     final episodes = tabState.allEpisodes ?? [];
//     if (episodes.isEmpty) return;
//
//     final episode = episodes[index];
//     if (episode.audioUrl != null && episode.audioUrl!.isNotEmpty) {
//       await _audioPlayer.setUrl(episode.audioUrl!);
//       _audioPlayer.play();
//       _startWaveform();
//     }
//     setState(() => _isPaused = false);
//   }
//
//   void _goToNextEpisode() {
//     final episodes = context.read<TabCubit>().state.allEpisodes ?? [];
//     if (_currentIndex + 1 < episodes.length) {
//       _pageController.animateToPage(
//         _currentIndex + 1,
//         duration: const Duration(milliseconds: 400),
//         curve: Curves.easeInOut,
//       );
//     }
//   }
//
//   void _onDoubleTap() {
//     setState(() => _showLike = true);
//     _likeAnimationController.forward(from: 0).then((_) {
//       setState(() => _showLike = false);
//     });
//   }
//
//   void _onTap() {
//     if (_isPaused) {
//       _playCurrent(_currentIndex);
//     } else {
//       _pauseCurrent();
//     }
//   }
//
//   @override
//   void dispose() {
//     _pageController.dispose();
//     _audioPlayer.dispose();
//     _likeAnimationController.dispose();
//     _waveformTimer?.cancel();
//     super.dispose();
//   }
//
//   Widget _buildWaveform() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: _waveform.map((height) {
//         return Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 2),
//           child: Container(
//             width: 3,
//             height: 30 * height + 4,
//             decoration: BoxDecoration(
//               color: Colors.white70,
//               borderRadius: BorderRadius.circular(2),
//             ),
//           ),
//         );
//       }).toList(),
//     );
//   }
//
//   Widget _buildProgressIndicator() {
//     double progress = 0;
//     if (_audioPlayer.duration != null) {
//       progress =
//           _audioPlayer.position.inMilliseconds /
//           (_audioPlayer.duration?.inMilliseconds ?? 1);
//     }
//     return Container(
//       height: 4,
//       width: double.infinity,
//       decoration: BoxDecoration(
//         color: Colors.white24,
//         borderRadius: BorderRadius.circular(2),
//       ),
//       child: FractionallySizedBox(
//         alignment: Alignment.centerLeft,
//         widthFactor: progress.clamp(0.0, 1.0),
//         child: Container(color: Colors.white),
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return BlocBuilder<TabCubit, TabState>(
//       builder: (context, tabState) {
//         final episodes = tabState.allEpisodes ?? [];
//         if (episodes.isEmpty) {
//           return const Center(child: Text("No episodes available"));
//         }
//
//         return PageView.builder(
//           controller: _pageController,
//           scrollDirection: Axis.vertical,
//           itemCount: episodes.length,
//           itemBuilder: (context, index) {
//             final episode = episodes[index];
//
//             return GestureDetector(
//               onDoubleTap: _onDoubleTap,
//               onTap: _onTap,
//               child: Stack(
//                 children: [
//                   // Background
//                   Container(color: Colors.black),
//
//                   // Top progress scrubber
//                   Positioned(
//                     top: 40,
//                     left: 0,
//                     right: 0,
//                     child: _buildProgressIndicator(),
//                   ),
//
//                   // Episode title & description
//                   Positioned(
//                     bottom: 120,
//                     left: 16,
//                     right: 16,
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           episode.title,
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 20,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           episode.description,
//                           style: const TextStyle(
//                             color: Colors.white70,
//                             fontSize: 16,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//
//                   // Audio waveform
//                   Positioned(
//                     bottom: 60,
//                     left: 0,
//                     right: 0,
//                     child: _buildWaveform(),
//                   ),
//
//                   // Actions: like, comment, share
//                   Positioned(
//                     right: 16,
//                     bottom: 60,
//                     child: Column(
//                       children: [
//                         IconButton(
//                           icon: const Icon(
//                             Icons.favorite_border,
//                             color: Colors.white,
//                             size: 32,
//                           ),
//                           onPressed: () {},
//                         ),
//                       ],
//                     ),
//                   ),
//
//                   if (_isPaused)
//                     const Center(
//                       child: Icon(
//                         Icons.play_arrow,
//                         color: Colors.white70,
//                         size: 100,
//                       ),
//                     ),
//                 ],
//               ),
//             );
//           },
//         );
//       },
//     );
//   }
// }
