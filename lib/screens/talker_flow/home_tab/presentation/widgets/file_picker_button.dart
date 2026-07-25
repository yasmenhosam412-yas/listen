import 'dart:io';
import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import '../../../../../core/utils/app_colors.dart';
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
          color: hasFile
              ? AppColors.primary2.withValues(alpha: 0.08)
              : HomePageTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasFile ? AppColors.primary2 : HomePageTheme.hairline,
            width: 1.2,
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
              color: AppColors.primary2,
              size: 26,
            ),
            const SizedBox(width: 12),
            Text(
              hasFile
                  ? (contentType == ContentType.audio
                      ? AppTexts.audioSelected
                      : 'Video Selected')
                  : (contentType == ContentType.audio
                      ? AppTexts.selectAudioFile
                      : 'Select Video File'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: hasFile
                    ? AppColors.primary2
                    : HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
