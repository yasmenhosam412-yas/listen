import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/widgets/custom_dropdown.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:uuid_v4/uuid_v4.dart';
import '../../../../../core/helpers/save_image_cloudinary.dart';
import '../../../podcasts_tab/presentation/manager/podcast_bloc.dart';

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
    context.read<HomeTalkerBloc>().add(GetPodcastEvent());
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

  Future<void> _publish(String catgeory) async {
    if (_titleController.text.isEmpty ||
        _descriptionController.text.isEmpty ||
        _selectedAudio == null ||
        _selectedImage == null) {
      Toasts.displayToast(
        AppTexts.pleaseFillAllFields,
        backGround: AppColors.primary2,
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      final imageUrl = await uploadImageToCloudinary(_selectedImage!.path);
      final audioUrl = await uploadAudioToCloudinary(_selectedAudio!.path);
      final uuid = UUIDv4().toString();

      if (!mounted) return;

      context.read<HomeTalkerBloc>().add(
        PublishEpisodeTalkerEvent(
          publishModel: PodcastEpisodePublishModel(
            imageUrl: imageUrl,
            title: _titleController.text,
            desc: _descriptionController.text,
            audioUrl: audioUrl,
            userId: FirebaseAuth.instance.currentUser!.uid,
            uuid: uuid,
            category: catgeory,
            viewers: 0,
            completions: 0,
            reviewMdoel: [],
            reviewsCount: 0,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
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
    return BlocConsumer<HomeTalkerBloc, HomeTalkerState>(
      listener: (context, state) {
        if (state.requestState == RequestState.loaded) {
          if (_isPublishing) {
            Toasts.displayToast("Episode published successfully");
            _resetFields();
          }
        }
        if (state.requestState == RequestState.error) {
          Toasts.displayToast(state.errorMessage);
          setState(() => _isPublishing = false);
        }
      },
      builder: (context, state) {
        if (state.requestStateGetPodcast == RequestState.loading ||
            state.requestStateGetPodcast == RequestState.initial) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary2),
          );
        }

        if (state.requestStateGetPodcast == RequestState.error) {
          return Center(child: Text(state.errorMessageGetPodcast));
        }

        if (state.podcastModel == null ||
            state.podcastModel?.podcastName == null ||
            state.podcastModel?.podcastName?.isEmpty == true) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: AppColors.primary2,
              title: Text(
                AppTexts.createPodcast,
                style: AppTextStyles.font16White,
              ),
              centerTitle: true,
            ),
            body: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 12,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppPadding.medium,
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: _isPublishing ? null : _pickImage,
                        child: Container(
                          width: MediaQuery.sizeOf(context).width * 0.5,
                          height: MediaQuery.sizeOf(context).width * 0.7,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.grey.shade200,
                            image: _selectedImage != null
                                ? DecorationImage(
                              image: FileImage(_selectedImage!),
                              fit: BoxFit.cover,
                            )
                                : null,
                          ),
                          child: _selectedImage == null
                              ? const Icon(Icons.add_a_photo, size: 40)
                              : null,
                        ),
                      ),
                    ),
                    CustomTextField(
                      controller: _titleController,
                      hintText: AppTexts.podcastTitle,
                    ),
                    CustomTextField(
                      controller: _descriptionController,
                      hintText: AppTexts.podcastDesc,
                    ),
                    CustomDropdown(
                      hintText: AppTexts.selectCatOne,
                      items: ListeningCategory.values,
                      onChanged: (name) {
                        setState(() => category = name!.displayName);
                      },
                    ),
                    BlocConsumer<HomeTalkerBloc, HomeTalkerState>(
                      listener: (context, state) {
                        if (state.requestState == RequestState.loaded &&
                            !_isPublishing) {
                          _resetFields();
                          context.read<HomeTalkerBloc>().add(GetPodcastEvent());
                        }

                        if (state.requestState == RequestState.error &&
                            !_isPublishing) {
                          Toasts.displayToast(state.errorMessage);
                        }
                      },
                      builder: (context, state) {
                        return Center(
                          child: SizedBox(
                            width: MediaQuery.sizeOf(context).width * 0.9,
                            child: CustomElevatedButton(
                              backgroundColor: AppColors.primary2,
                              text: (state.requestState == RequestState.loading)
                                  ? AppTexts.loading
                                  : AppTexts.createPodcast,
                              onPressed:
                                  (state.requestState == RequestState.loading)
                                  ? null
                                  : () {
                                      context.read<HomeTalkerBloc>().add(
                                        CreatePodcastEvent(
                                          podcastModel: PodcastModel(
                                            podcastImage:
                                                _selectedImage?.path ?? "",
                                            podcastName: _titleController.text,
                                            podcastDesc:
                                                _descriptionController.text,
                                            podcastCategory: category,
                                          ),
                                        ),
                                      );
                                    },
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            centerTitle: true,
            title: Text(
              AppTexts.createPodcastEpisode,
              style: AppTextStyles.font16Black,
            ),
            actions: [
              IconButton(
                onPressed: () {
                  context.go(Routes.login);
                  FirebaseAuth.instance.signOut();
                },
                icon: const Icon(Icons.logout),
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
                        Center(
                          child: GestureDetector(
                            onTap: _isPublishing ? null : _pickImage,
                            child: Container(
                              width: MediaQuery.sizeOf(context).width * 0.5,
                              height: MediaQuery.sizeOf(context).width * 0.7,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: Colors.grey.shade200,
                                image: _selectedImage != null
                                    ? DecorationImage(
                                  image: FileImage(_selectedImage!),
                                  fit: BoxFit.cover,
                                )
                                    : null,
                              ),
                              child: _selectedImage == null
                                  ? const Icon(Icons.add_a_photo, size: 40)
                                  : null,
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
                                      ? AppTexts.selectAudioFile
                                      : AppTexts.audioSelected,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        CustomElevatedButton(
                          onPressed: _isPublishing ? null : (){
                            _publish(state.podcastModel?.podcastCategory ?? "");
                          },
                          text: _isPublishing
                              ? AppTexts.loading
                              : AppTexts.publishPodcast,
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
                    color: Colors.black.withValues(alpha: 0.3),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
