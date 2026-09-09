import 'dart:io';
import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/enums.dart';

class FilePickerButton extends StatelessWidget {
  final File? selectedFile;
  final ContentType contentType;
  final bool isPublishing;
  final VoidCallback onTap;

  const FilePickerButton({
    super.key,
    required this.selectedFile,
    required this.contentType,
    required this.isPublishing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = selectedFile != null;
    return GestureDetector(
      onTap: isPublishing ? null : onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: hasFile ? HomePageTheme.inkPrimary : HomePageTheme.surface,
          borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
          border: Border.all(
            color: hasFile ? HomePageTheme.inkPrimary : HomePageTheme.hairline,
          ),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasFile
                  ? Icons.check_circle_rounded
                  : (contentType == ContentType.audio
                      ? Icons.audio_file_outlined
                      : Icons.video_file_outlined),
              color: hasFile ? HomePageTheme.canvas : HomePageTheme.inkPrimary,
              size: 26,
            ),
            const SizedBox(width: 12),
            Text(
              hasFile
                  ? (contentType == ContentType.audio
                      ? AppTexts.audioSelected
                      : AppTexts.videoSelected)
                  : (contentType == ContentType.audio
                      ? AppTexts.selectAudioFile
                      : AppTexts.selectVideoFile),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: hasFile
                    ? HomePageTheme.canvas
                    : HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
