import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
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
    return GestureDetector(
      onTap: isPublishing ? null : onTap,
      child: Container(
        height: 65,
        decoration: BoxDecoration(
          color: selectedFile == null
              ? Colors.white
              : AppColors.primary2.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selectedFile == null
                ? Colors.grey.shade300
                : AppColors.primary2,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selectedFile == null
                  ? (contentType == ContentType.audio
                        ? Icons.audio_file_outlined
                        : Icons.video_file_outlined)
                  : Icons.check_circle_rounded,
              color: AppColors.primary2,
              size: 28,
            ),
            const SizedBox(width: 12),
            Text(
              selectedFile == null
                  ? (contentType == ContentType.audio
                        ? AppTexts.selectAudioFile
                        : "Select Video File")
                  : (contentType == ContentType.audio
                        ? AppTexts.audioSelected
                        : "Video Selected"),
              style: AppTextStyles.font14Black.copyWith(
                fontWeight: FontWeight.w600,
                color: selectedFile == null
                    ? Colors.black87
                    : AppColors.primary2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
