import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:liste/core/utils/app_colors.dart';

class YoutubePlayerDialog extends StatefulWidget {
  final String videoUrl;
  final String title;

  const YoutubePlayerDialog({
    super.key,
    required this.videoUrl,
    required this.title,
  });

  @override
  State<YoutubePlayerDialog> createState() => _YoutubePlayerDialogState();
}

class _YoutubePlayerDialogState extends State<YoutubePlayerDialog> {
  late YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    final videoId = YoutubePlayer.convertUrlToId(widget.videoUrl);
    _controller = YoutubePlayerController(
      initialVideoId: videoId ?? '',
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        showLiveFullscreenButton: false,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              widget.title,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          YoutubePlayer(
            controller: _controller,
            showVideoProgressIndicator: true,
            progressIndicatorColor: AppColors.primary2,
            progressColors: const ProgressBarColors(
              playedColor: AppColors.primary2,
              handleColor: AppColors.primary2,
            ),
            bottomActions: const [
              SizedBox(width: 14),
              CurrentPosition(),
              SizedBox(width: 8),
              ProgressBar(
                isExpanded: true,
                colors: ProgressBarColors(
                  playedColor: AppColors.primary2,
                  handleColor: AppColors.primary2,
                ),
              ),
              RemainingDuration(),
              PlaybackSpeedButton(),
            ],
          ),
        ],
      ),
    );
  }
}
