import 'dart:io';
import 'package:flutter/material.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/enums.dart';
import '../../../../../core/widgets/custom_text_field.dart';
import 'custom_dropdown.dart';
import 'podcast_image_picker.dart';
import '../../../../../core/widgets/custom_elevated_button.dart';
import '../../../../../core/utils/app_colors.dart';

class CreatePodcastBody extends StatelessWidget {
  final File? selectedImage;
  final String? imageUrl;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final ListeningCategory? selectedCategory;
  final bool isPublishing;
  final bool isEditing;
  final VoidCallback onPickImage;
  final Function(ListeningCategory?) onCategoryChanged;
  final VoidCallback onCreateChannel;

  const CreatePodcastBody({
    super.key,
    required this.selectedImage,
    this.imageUrl,
    required this.titleController,
    required this.descriptionController,
    required this.selectedCategory,
    required this.isPublishing,
    this.isEditing = false,
    required this.onPickImage,
    required this.onCategoryChanged,
    required this.onCreateChannel,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final dockClearance = TalkerBottomNavBar.clearance(bottomPad);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, dockClearance),
      child: Column(
        children: [
          PodcastImagePicker(
            selectedImage: selectedImage,
            imageUrl: imageUrl,
            label: AppTexts.selectChannelPhoto,
            isPublishing: isPublishing,
            onTap: onPickImage,
          ),
          const SizedBox(height: 28),
          CustomTextField(
            controller: titleController,
            hintText: AppTexts.titleChannel,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: descriptionController,
            hintText: AppTexts.descChannel,
            maxLines: 3,
          ),
          const SizedBox(height: 14),
          CustomDropdown(
            hintText: AppTexts.selectCatOne,
            items: ListeningCategory.values,
            value: selectedCategory,
            onChanged: onCategoryChanged,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: CustomElevatedButton(
              backgroundColor: AppColors.primary2,
              text: isPublishing
                  ? AppTexts.loading
                  : (isEditing
                      ? AppTexts.updateChannel
                      : AppTexts.createChannel),
              onPressed: isPublishing ? null : onCreateChannel,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
