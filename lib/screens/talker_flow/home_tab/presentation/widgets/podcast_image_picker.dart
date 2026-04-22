import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';

class PodcastImagePicker extends StatelessWidget {
  final File? selectedImage;
  final VoidCallback onTap;
  final String label;
  final double width;
  final double height;
  final bool isPublishing;

  const PodcastImagePicker({
    super.key,
    required this.selectedImage,
    required this.onTap,
    required this.label,
    this.width = 160,
    this.height = 200,
    this.isPublishing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: isPublishing ? null : onTap,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.grey.shade200),
            image: selectedImage != null
                ? DecorationImage(
                    image: FileImage(selectedImage!),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: selectedImage == null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.add_a_photo_outlined,
                      size: 40,
                      color: AppColors.primary2,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: AppTextStyles.font14Black.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                )
              : null,
        ),
      ),
    );
  }
}
