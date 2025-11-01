import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/custom_dropdown.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:uuid_v4/uuid_v4.dart';
import '../../../../../core/helpers/save_image_cloudinary.dart';
import '../../../podcasts_tab/presentation/manager/podcast_bloc.dart';
import '../../../podcasts_tab/presentation/manager/podcast_state.dart';

class PublishTabScreen extends StatefulWidget {
  const PublishTabScreen({super.key});

  @override
  State<PublishTabScreen> createState() => _PublishTabScreenState();
}

class _PublishTabScreenState extends State<PublishTabScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  File? _selectedAudio;
  File? _selectedImage;
  bool _isPublishing = false;
  String category = "";

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
  }

  void _loadEpisodes() {
    context.read<PodcastBloc>().add(GetPublishEpisodeTalkerEvent());
  }

  Future<void> _pickAudio() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav', 'm4a', 'aac'],
      );
      if (result != null && result.files.single.path != null) {
        setState(() => _selectedAudio = File(result.files.single.path!));
      }
    } catch (e) {
      Toasts.displayToast('Error picking audio: $e');
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() => _selectedImage = File(pickedFile.path));
      }
    } catch (e) {
      Toasts.displayToast('Error picking image: $e');
    }
  }

  Future<void> _publish() async {
    if (_titleController.text.isEmpty ||
        _descriptionController.text.isEmpty ||
        _selectedAudio == null ||
        _selectedImage == null) {
      Toasts.displayToast(
        AppTexts.please_fill_all_fields,
        backGround: AppColors.primary2,
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      final imageUrl = await uploadImageToCloudinary(_selectedImage!.path);
      final audioUrl = await uploadAudioToCloudinary(_selectedAudio!.path);
      final uuid = UUIDv4().toString();

      context.read<HomeTalkerBloc>().add(
        PublishEpisodeTalkerEvent(
          publishModel: PodcastEpisodePublishModel(
            imageUrl: imageUrl,
            title: _titleController.text,
            desc: _descriptionController.text,
            audioUrl: audioUrl,
            userId: FirebaseAuth.instance.currentUser!.uid,
            uuid: uuid,
            category: category,
            viewers: 0,
            completions: 0,
            reviewMdoel: [],
            reviews_count: 0,
          ),
        ),
      );
    } catch (e) {
      Toasts.displayToast('Failed to publish podcast: $e');
      setState(() => _isPublishing = false);
    }
  }

  void _resetFields() {
    _titleController.clear();
    _descriptionController.clear();
    setState(() {
      _selectedAudio = null;
      _selectedImage = null;
      _isPublishing = false;
      category = "";
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeTalkerBloc, HomeTalkerState>(
      listener: (context, state) {
        if (state.requestState == RequestState.loaded) {
          Toasts.displayToast(
            AppTexts.podcast_published_successfully,
            backGround: AppColors.primary2,
          );
          _resetFields();
          _loadEpisodes();
        }

        if (state.requestState == RequestState.error) {
          Toasts.displayToast(
            'Failed to publish podcast: ${state.errorMessage}',
            backGround: Colors.redAccent,
          );
          setState(() => _isPublishing = false);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          centerTitle: true,
          title: Text(
            AppTexts.create_podcast_episode,
            style: AppTextStyles.font16Black,
          ),
          actions: [
            IconButton(
              onPressed: () {
                context.go(Routes.login);
                FirebaseAuth.instance.signOut();
              },
              icon: Icon(Icons.logout),
            ),
          ],
        ),
        body: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        onTap: _isPublishing ? null : _pickImage,
                        child: _selectedImage == null
                            ? Container(
                                height: 150,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.image,
                                    size: 40,
                                    color: Colors.grey,
                                  ),
                                ),
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  _selectedImage!,
                                  height: 150,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),
                      const SizedBox(height: 20),
                      CustomTextField(
                        controller: _titleController,
                        hintText: AppTexts.title,
                        enabled: !_isPublishing,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _descriptionController,
                        maxLines: 4,
                        hintText: AppTexts.description,
                        enabled: !_isPublishing,
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: _isPublishing ? null : _pickAudio,
                        child: Container(
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade400),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _selectedAudio == null
                                    ? Icons.audiotrack
                                    : Icons.check_circle,
                                color: AppColors.primary2,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _selectedAudio == null
                                    ? AppTexts.select_audio_file
                                    : AppTexts.audio_selected,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      CustomDropdown(
                        items: ListeningCategory.values,
                        onChanged: (name) {
                          if (!_isPublishing) {
                            setState(() => category = name!.displayName);
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      CustomElevatedButton(
                        onPressed: _isPublishing ? null : _publish,
                        text: _isPublishing
                            ? AppTexts.loading
                            : AppTexts.publish_podcast,
                        backgroundColor: AppColors.primary2,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            AnimatedOpacity(
              opacity: _isPublishing ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: IgnorePointer(
                ignoring: !_isPublishing,
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                  child: const Center(
                    child: CircularProgressIndicator(color: AppColors.primary2),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
