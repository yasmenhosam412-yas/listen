import 'dart:io';
import 'package:flutter/material.dart';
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
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        children: [
          const SizedBox(height: 30),
          PodcastImagePicker(
            selectedImage: selectedImage,
            imageUrl: imageUrl,
            label: AppTexts.selectChannelPhoto,
            isPublishing: isPublishing,
            onTap: onPickImage,
          ),
          const SizedBox(height: 40),
          CustomTextField(
            controller: titleController,
            hintText: AppTexts.titleChannel,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: descriptionController,
            hintText: AppTexts.descChannel,
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          CustomDropdown(
            hintText: AppTexts.selectCatOne,
            items: ListeningCategory.values,
            value: selectedCategory,
            onChanged: onCategoryChanged,
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: CustomElevatedButton(
              backgroundColor: AppColors.primary2,
              text: isPublishing
                  ? AppTexts.loading
                  : (isEditing ? AppTexts.updateChannel : AppTexts.createChannel),
              onPressed: isPublishing ? null : onCreateChannel,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
