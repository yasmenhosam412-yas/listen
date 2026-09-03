import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PodcastImagePicker extends StatelessWidget {
  final File? selectedImage;
  final String? imageUrl;
  final VoidCallback onTap;
  final String label;
  final double width;
  final double height;
  final bool isPublishing;

  const PodcastImagePicker({
    super.key,
    required this.selectedImage,
    this.imageUrl,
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
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
            color: HomePageTheme.surface,
            boxShadow: HomePageTheme.cardShadow,
            border: Border.all(color: HomePageTheme.hairline),
          ),
          child: _buildImageContent(),
        ),
      ),
    );
  }

  Widget _buildImageContent() {
    if (selectedImage != null) {
      return Image.file(selectedImage!, fit: BoxFit.cover);
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        errorWidget: (context, url, error) => Icon(
          Icons.error_outline_rounded,
          color: HomePageTheme.inkMuted,
        ),
      );
    } else {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: HomePageTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(HomePageTheme.radiusSm),
            ),
            child: Icon(
              Icons.add_a_photo_outlined,
              size: 24,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ),
        ],
      );
    }
  }
}
