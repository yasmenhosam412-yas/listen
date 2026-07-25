import 'dart:io';
import 'package:flutter/material.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/enums.dart';
import '../../../../../core/widgets/custom_text_field.dart';
import '../../../../../core/widgets/custom_elevated_button.dart';
import '../../../../../core/utils/app_colors.dart';
import 'content_type_selector.dart';
import 'podcast_image_picker.dart';
import 'rss_info_card.dart';
import 'file_picker_button.dart';
import 'divider_with_text.dart';
import 'info_box.dart';

class CreateEpisodeBody extends StatelessWidget {
  final ContentType contentType;
  final File? selectedImage;
  final File? selectedFile;
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final TextEditingController driveLinkController;
  final bool isPublishing;
  final Function(ContentType) onTypeChanged;
  final VoidCallback onPickImage;
  final VoidCallback onPickFile;
  final Function(String) onDriveLinkChanged;
  final VoidCallback onPublish;

  const CreateEpisodeBody({
    super.key,
    required this.contentType,
    required this.selectedImage,
    required this.selectedFile,
    required this.titleController,
    required this.descriptionController,
    required this.driveLinkController,
    required this.isPublishing,
    required this.onTypeChanged,
    required this.onPickImage,
    required this.onPickFile,
    required this.onDriveLinkChanged,
    required this.onPublish,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final dockClearance = TalkerBottomNavBar.clearance(bottomPad);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, dockClearance),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ContentTypeSelector(
            selectedType: contentType,
            onTypeChanged: onTypeChanged,
          ),
          const SizedBox(height: 24),
          if (contentType != ContentType.rss) ...[
            PodcastImagePicker(
              selectedImage: selectedImage,
              label: AppTexts.selectImage,
              width: 140,
              height: 180,
              isPublishing: isPublishing,
              onTap: onPickImage,
            ),
            const SizedBox(height: 24),
            CustomTextField(
              controller: titleController,
              hintText: AppTexts.title,
              enabled: !isPublishing,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: descriptionController,
              maxLines: 4,
              hintText: AppTexts.description,
              enabled: !isPublishing,
            ),
            const SizedBox(height: 18),
          ],
          if (contentType == ContentType.rss) ...[
            const RssInfoCard(),
            const SizedBox(height: 24),
          ],
          if (contentType != ContentType.youtube &&
              contentType != ContentType.rss) ...[
            FilePickerButton(
              selectedFile: selectedFile,
              contentType: contentType,
              isPublishing: isPublishing,
              onTap: onPickFile,
            ),
            const DividerWithText(text: 'OR'),
            const InfoBox(
              text:
                  'Enter a direct link to your media (Google Drive, Dropbox, etc.)',
            ),
            const SizedBox(height: 14),
          ],
          CustomTextField(
            controller: driveLinkController,
            hintText: _getHintText(),
            enabled: !isPublishing,
            onChanged: onDriveLinkChanged,
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 52,
            child: CustomElevatedButton(
              onPressed: isPublishing ? null : onPublish,
              text: isPublishing ? AppTexts.loading : 'Publish Content',
              backgroundColor: AppColors.primary2,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  String _getHintText() {
    if (contentType == ContentType.youtube) return 'Paste YouTube link...';
    if (contentType == ContentType.rss) return 'Paste RSS feed link...';
    return 'Paste link here...';
  }
}
