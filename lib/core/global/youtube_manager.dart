// import 'dart:async';
// import 'package:audio_service/audio_service.dart';
// import 'package:flutter/foundation.dart';
// import 'package:liste/core/utils/toasts.dart';
// import 'package:youtube_explode_dart/youtube_explode_dart.dart';
// import '../../main.dart';
// import '../utils/enums.dart';
//
// class YoutubeManager extends ChangeNotifier {
//   static final YoutubeManager _instance = YoutubeManager._internal();
//   static const Duration _manifestQuickTimeout = Duration(seconds: 12);
//   static const Duration _manifestRetryTimeout = Duration(seconds: 30);
//
//   factory YoutubeManager() => _instance;
//
//   String? _activeVideoId;
//   StreamSubscription? _mediaItemSub;
//   bool _isExtracting = false;
//
//   bool get isExtracting => _isExtracting;
//
//   YoutubeManager._internal() {
//     _mediaItemSub = audioHandler.mediaItem.listen(_handleMediaItemChange);
//   }
//
//   Future<void> _handleMediaItemChange(MediaItem? item) async {
//     if (item == null) return;
//
//     final isYoutube = item.extras?['contentType'] == ContentType.youtube.name;
//     final isExtracted = item.extras?['isYoutubeExtracted'] == true;
//
//     if (isYoutube && !isExtracted) {
//       await extractAndPlay(item);
//     } else if (isExtracted) {
//       _isExtracting = false;
//       notifyListeners();
//     }
//   }
//
//   Future<void> extractAndPlay(MediaItem item) async {
//     try {
//       final videoIdString = _extractVideoId(item.id);
//       if (videoIdString == null) {
//         debugPrint("YoutubeManager: Invalid Video ID ${item.id}");
//         _updateAudioHandlerError();
//         return;
//       }
//
//       if (_activeVideoId == videoIdString && _isExtracting) return;
//
//       _activeVideoId = videoIdString;
//       _isExtracting = true;
//       notifyListeners();
//
//       debugPrint("YoutubeManager: Extracting audio for $videoIdString");
//
//       final candidateUrls = await _extractAudioUrls(videoIdString);
//       final audioUrl = candidateUrls.first;
//
//       debugPrint("YoutubeManager: Extraction successful for $videoIdString");
//
//       final newItem = item.copyWith(
//         id: audioUrl,
//         extras: {
//           ...item.extras ?? {},
//           'isYoutubeExtracted': true,
//           'originalYoutubeId': item.id,
//           'ytCandidateUrls': candidateUrls,
//           'ytCandidateIndex': 0,
//         },
//       );
//
//       // This will update the AudioHandler which will then start playing the direct audio URL
//       await audioHandler.updateMediaItem(newItem);
//     } catch (e) {
//       debugPrint("YoutubeManager: Error extracting audio: $e");
//       _isExtracting = false;
//       _activeVideoId = null;
//       notifyListeners();
//       _updateAudioHandlerError();
//       Toasts.displayToast(
//         "Unable to load YouTube audio. Please try again later.",
//       );
//     }
//   }
//
//   Future<List<String>> _extractAudioUrls(String videoId) async {
//     for (var attempt = 1; attempt <= 2; attempt++) {
//       final yt = YoutubeExplode();
//       try {
//         debugPrint("YoutubeManager: Extraction attempt $attempt for $videoId");
//         final timeout = attempt == 1
//             ? _manifestQuickTimeout
//             : _manifestRetryTimeout;
//         final manifest = await yt.videos.streamsClient
//             .getManifest(videoId)
//             .timeout(timeout);
//         final urls = _buildCandidateUrls(manifest);
//         if (urls.isEmpty) {
//           throw StateError("No audio URLs extracted");
//         }
//         return urls;
//       } on TimeoutException {
//         if (attempt == 1) {
//           debugPrint(
//             "YoutubeManager: Quick attempt timed out, retrying for $videoId",
//           );
//           continue;
//         }
//         rethrow;
//       } finally {
//         yt.close();
//       }
//     }
//     throw TimeoutException("Manifest extraction failed for $videoId");
//   }
//
//   List<String> _buildCandidateUrls(StreamManifest manifest) {
//     final audioCandidates = _pickPreferredAudioStreams(manifest)
//         .map((s) => s.url.toString())
//         .toList();
//     final muxedCandidates = _pickPreferredMuxedStreams(manifest)
//         .map((s) => s.url.toString())
//         .toList();
//
//     final combined = <String>[];
//     for (final url in [...audioCandidates, ...muxedCandidates]) {
//       if (!combined.contains(url)) {
//         combined.add(url);
//       }
//     }
//
//     // Keep fallback chain short and fast.
//     return combined.take(6).toList();
//   }
//
//   List<AudioOnlyStreamInfo> _pickPreferredAudioStreams(StreamManifest manifest) {
//     final audioStreams = manifest.audioOnly.toList();
//     if (audioStreams.isEmpty) {
//       throw StateError("No audio streams found in manifest");
//     }
//
//     final m4aOrAac = <AudioOnlyStreamInfo>[];
//     final others = <AudioOnlyStreamInfo>[];
//     for (final stream in audioStreams) {
//       final container = stream.container.name.toLowerCase();
//       final codec = stream.audioCodec.toString().toLowerCase();
//       final isM4aOrMp4 = container.contains('m4a') || container.contains('mp4');
//       final isAac = codec.contains('mp4a') || codec.contains('aac');
//       if (isM4aOrMp4 || isAac) {
//         m4aOrAac.add(stream);
//       } else {
//         others.add(stream);
//       }
//     }
//
//     m4aOrAac.sort(
//       (a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond),
//     );
//     others.sort(
//       (a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond),
//     );
//
//     // Keep this short for fast fallback attempts.
//     return [...m4aOrAac, ...others].take(4).toList();
//   }
//
//   List<MuxedStreamInfo> _pickPreferredMuxedStreams(StreamManifest manifest) {
//     final muxed = manifest.muxed.toList();
//     if (muxed.isEmpty) return [];
//
//     final mp4 = <MuxedStreamInfo>[];
//     final others = <MuxedStreamInfo>[];
//     for (final stream in muxed) {
//       final container = stream.container.name.toLowerCase();
//       if (container.contains('mp4') || container.contains('m4a')) {
//         mp4.add(stream);
//       } else {
//         others.add(stream);
//       }
//     }
//
//     mp4.sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
//     others.sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
//
//     return [...mp4, ...others].take(2).toList();
//   }
//
//   String? _extractVideoId(String rawUrlOrId) {
//     // Correctly use the VideoId.parseVideoId from youtube_explode_dart
//     final parsedByPackage = VideoId.parseVideoId(rawUrlOrId);
//     if (parsedByPackage != null) {
//       return parsedByPackage;
//     }
//
//     try {
//       final uri = Uri.parse(rawUrlOrId.trim());
//       final host = uri.host.toLowerCase();
//
//       if (host.contains('youtu.be')) {
//         final segment = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
//         if (segment.isNotEmpty) return segment;
//       }
//
//       if (host.contains('youtube.com') || host.contains('m.youtube.com')) {
//         final v = uri.queryParameters['v'];
//         if (v != null && v.isNotEmpty) return v;
//
//         if (uri.pathSegments.length >= 2 &&
//             (uri.pathSegments.first == 'shorts' ||
//                 uri.pathSegments.first == 'embed')) {
//           final segment = uri.pathSegments[1];
//           if (segment.isNotEmpty) return segment;
//         }
//       }
//     } catch (_) {
//       // Fall through to returning null.
//     }
//
//     return null;
//   }
//
//   void _updateAudioHandlerError() {
//     audioHandler.playbackState.add(
//       audioHandler.playbackState.value.copyWith(
//         processingState: AudioProcessingState.error,
//         playing: false,
//       ),
//     );
//   }
//
//   void clear() {
//     _activeVideoId = null;
//     _isExtracting = false;
//     notifyListeners();
//   }
//
//   @override
//   void dispose() {
//     _mediaItemSub?.cancel();
//     super.dispose();
//   }
// }
