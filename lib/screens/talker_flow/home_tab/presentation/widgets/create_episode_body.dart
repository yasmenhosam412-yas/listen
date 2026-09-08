import 'dart:io';
import 'package:flutter/material.dart';
import 'package:liste/screens/talker_flow/core/talker_nav.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/enums.dart';
import '../../../../../core/widgets/custom_text_field.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/core/talker_chrome.dart';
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
  final TextEditingController categoryController;
  final List<String> existingCategories;
  final bool isPublishing;
  final Function(ContentType) onTypeChanged;
  final VoidCallback onPickImage;
  final VoidCallback onPickFile;
  final Function(String) onDriveLinkChanged;
  final VoidCallback onPublish;
  final String? episodeQuotaLabel;
  final VoidCallback? onQuotaTap;
  final bool rssLocked;
  final VoidCallback? onRssLocked;
  final bool publishLocked;
  final VoidCallback? onPublishLocked;
  final Widget? extra;

  const CreateEpisodeBody({
    super.key,
    required this.contentType,
    required this.selectedImage,
    required this.selectedFile,
    required this.titleController,
    required this.descriptionController,
    required this.driveLinkController,
    required this.categoryController,
    this.existingCategories = const [],
    required this.isPublishing,
    required this.onTypeChanged,
    required this.onPickImage,
    required this.onPickFile,
    required this.onDriveLinkChanged,
    required this.onPublish,
    this.episodeQuotaLabel,
    this.onQuotaTap,
    this.rssLocked = false,
    this.onRssLocked,
    this.publishLocked = false,
    this.onPublishLocked,
    this.extra,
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
          if (episodeQuotaLabel != null) ...[
            TalkerQuotaBanner(
              label: episodeQuotaLabel!,
              onTap: onQuotaTap,
              padded: false,
            ),
            const SizedBox(height: 12),
          ],
          ContentTypeSelector(
            selectedType: contentType,
            onTypeChanged: onTypeChanged,
            rssLocked: rssLocked,
            onRssLocked: onRssLocked,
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
            const SizedBox(height: 14),
            _EpisodeCategoryPicker(
              controller: categoryController,
              existingCategories: existingCategories,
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
          const SizedBox(height: 16),
          if (extra != null) ...[
            extra!,
            const SizedBox(height: 16),
          ],
          TalkerInkButton(
            label: isPublishing
                ? AppTexts.loading
                : publishLocked
                    ? AppTexts.premiumCta
                    : 'Publish Content',
            icon: publishLocked ? Icons.lock_rounded : null,
            onPressed: isPublishing
                ? null
                : publishLocked
                    ? onPublishLocked
                    : onPublish,
            enabled: !isPublishing,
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

class _EpisodeCategoryPicker extends StatefulWidget {
  const _EpisodeCategoryPicker({
    required this.controller,
    required this.existingCategories,
    required this.enabled,
  });

  final TextEditingController controller;
  final List<String> existingCategories;
  final bool enabled;

  @override
  State<_EpisodeCategoryPicker> createState() => _EpisodeCategoryPickerState();
}

class _EpisodeCategoryPickerState extends State<_EpisodeCategoryPicker> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant _EpisodeCategoryPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _selectCategory(String name) {
    final current = widget.controller.text.trim();
    if (current.toLowerCase() == name.toLowerCase()) {
      widget.controller.clear();
      return;
    }
    widget.controller.value = TextEditingValue(
      text: name,
      selection: TextSelection.collapsed(offset: name.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.controller.text.trim();
    final chips = widget.existingCategories
        .where((name) => name.trim().isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (chips.isNotEmpty) ...[
          Text(
            AppTexts.episodeCategoryExisting,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: HomePageTheme.inkPrimary.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final name in chips)
                FilterChip(
                  label: Text(name),
                  selected: selected.toLowerCase() == name.toLowerCase(),
                  onSelected: widget.enabled ? (_) => _selectCategory(name) : null,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: selected.toLowerCase() == name.toLowerCase()
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: selected.toLowerCase() == name.toLowerCase()
                        ? HomePageTheme.canvas
                        : HomePageTheme.inkPrimary,
                  ),
                  selectedColor: HomePageTheme.inkPrimary,
                  backgroundColor: HomePageTheme.surface,
                  side: BorderSide(
                    color: selected.toLowerCase() == name.toLowerCase()
                        ? HomePageTheme.inkPrimary
                        : HomePageTheme.hairline,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        CustomTextField(
          controller: widget.controller,
          hintText: AppTexts.episodeCategoryHint,
          enabled: widget.enabled,
        ),
      ],
    );
  }
}
