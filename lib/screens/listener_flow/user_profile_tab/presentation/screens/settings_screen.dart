import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';

import '../../../../../core/errors/errors_handle.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/paddings.dart';
import '../../../../../core/utils/toasts.dart';
import '../../../../../core/widgets/custom_elevated_button.dart';
import '../../../../../core/widgets/custom_text_field.dart';
import '../controllers/profile_state.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel userModel;

  const SettingsScreen({super.key, required this.userModel});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _usernameController = TextEditingController();
  late TextEditingController _oldPassController;
  late TextEditingController _newPassController;
  late TextEditingController _confirmPassController;

  File? _imageFile;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.userModel.username;
    _oldPassController = TextEditingController();
    _newPassController = TextEditingController();
    _confirmPassController = TextEditingController();
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveChanges() async {
    if (_usernameController.text.isNotEmpty) {
      context.read<ProfileBloc>().add(
        EditUserProfileEvent(
          uid: FirebaseAuth.instance.currentUser!.uid,
          username: _usernameController.text,
          image: _imageFile?.path ?? "",
        ),
      );
    } else {
      Toasts.displayToast("Please Enter Your Username");
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.black),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Change User Profile Info",
                style: AppTextStyles.font16Black.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey.shade200,
                  child: ClipOval(
                    child: _imageFile != null
                        ? Image.file(
                            _imageFile!,
                            height: 120,
                            width: 120,
                            fit: BoxFit.cover,
                          )
                        : CachedNetworkImage(
                            imageUrl: widget.userModel.image,
                            height: 120,
                            width: 120,
                            fit: BoxFit.cover,
                            placeholder: (context, url) =>
                                Container(color: Colors.grey.shade300),
                            errorWidget: (context, url, error) => Icon(
                              Icons.person,
                              size: 60,
                              color: AppColors.primary2,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: CustomTextField(
                  controller: _usernameController,
                  hintText: 'Username',
                ),
              ),
              const SizedBox(height: 20),
              BlocConsumer<ProfileBloc, ProfileState>(
                listenWhen: (previous, current) =>
                    previous.profileEditState != current.profileEditState,
                listener: (context, state) {
                  if (state.profileEditState == RequestState.loaded) {
                    Toasts.displayToast("Profile Changed Successfully");
                  } else if (state.profileEditState == RequestState.error &&
                      state.error != null &&
                      state.error!.isNotEmpty) {
                    Toasts.displayToast(state.error.toString());
                  }
                },
                builder: (context, state) {
                  final isLoading =
                      state.profileEditState == RequestState.loading;
                  return SizedBox(
                    width: double.infinity,
                    child: CustomElevatedButton(
                      text: isLoading ? "Saving..." : "Save Changes",
                      onPressed: isLoading ? null : _saveChanges,
                      backgroundColor: AppColors.primary2,
                    ),
                  );
                },
              ),
              const SizedBox(height: 30),
              Text(
                "Change Password",
                style: AppTextStyles.font16Black.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: CustomTextField(
                  controller: _oldPassController,
                  hintText: 'Old Password',
                  obscureText: true,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: CustomTextField(
                  controller: _newPassController,
                  hintText: 'New Password',
                  obscureText: true,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: CustomTextField(
                  controller: _confirmPassController,
                  hintText: "Confirm New Password",
                  obscureText: true,
                ),
              ),
              const SizedBox(height: 20),
              BlocConsumer<ProfileBloc, ProfileState>(
                listenWhen: (previous, current) =>
                    previous.profileEditPassState != current.profileEditPassState,
                listener: (context, state) {
                  if (state.profileEditPassState == RequestState.loaded) {
                    Toasts.displayToast("Password Changed Successfully");
                    _oldPassController.clear();
                    _newPassController.clear();
                    _confirmPassController.clear();
                  } else if (state.profileEditPassState == RequestState.error &&
                      state.error != null &&
                      state.error!.isNotEmpty) {
                    Toasts.displayToast(
                      ErrorsHandle.getErrorMessage(
                        context,
                        state.error.toString(),
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  final isLoading =
                      state.profileEditPassState == RequestState.loading;

                  return SizedBox(
                    width: double.infinity,
                    child: CustomElevatedButton(
                      text: isLoading ? "Please Wait..." : "Update Password",
                      onPressed: (isLoading)
                          ? null
                          : () {
                              if (_newPassController.text.isNotEmpty &&
                                  _oldPassController.text.isNotEmpty &&
                                  _confirmPassController.text.isNotEmpty) {
                                if (_newPassController.text ==
                                    _confirmPassController.text) {
                                  context.read<ProfileBloc>().add(
                                    ChangePassEvent(
                                      oldpass: _oldPassController.text,
                                      newpass: _newPassController.text,
                                    ),
                                  );
                                } else {
                                  Toasts.displayToast(
                                    AppTexts.passwordsDoNotMatch,
                                  );
                                }
                              } else {
                                Toasts.displayToast("Please Enter All Fields");
                                return;
                              }
                            },
                      backgroundColor: AppColors.primary2,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Expanded(
              child: CustomElevatedButton(
                text: "Logout",
                onPressed: () async {
                  final shouldDelete = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: Colors.white,
                      title: Text(
                        'Confirm Logout',
                        style: AppTextStyles.font16Black,
                      ),
                      content: Text(
                        'Are you sure you want to Logout',
                        style: AppTextStyles.font14Black,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: Text(
                            'Cancel',
                            style: AppTextStyles.font14Black,
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: Text(
                            'Logout',
                            style: TextStyle(color: AppColors.primary2),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (shouldDelete != true) return;
                  if(!context.mounted)return;
                  context.go(Routes.login);
                  FirebaseAuth.instance.signOut();
                },
                backgroundColor: AppColors.primary2,
                borderRadius: 12,
                textColor: Colors.white,
              ),
            ),
            SizedBox(width: AppPadding.medium),
            Expanded(
              child: CustomElevatedButton(
                text: "Delete Account",
                onPressed: () async {
                  final shouldDelete = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: Colors.white,
                      title: Text(
                        'Confirm Deletion',
                        style: AppTextStyles.font16Black,
                      ),
                      content: Text(
                        'Are you sure you want to delete your account? This action cannot be undone.',
                        style: AppTextStyles.font14Black,
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: Text(
                            'Cancel',
                            style: AppTextStyles.font14Black,
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: Text(
                            'Delete',
                            style: TextStyle(color: AppColors.primary2),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (shouldDelete != true) return;

                  final user = FirebaseAuth.instance.currentUser;
                  if (user == null) return;

                  try {
                    await user.delete();
                    if(!context.mounted)return;

                    context.go(Routes.login);
                  } on FirebaseAuthException catch (e) {
                    if (e.code == 'requires-recent-login') {
                      if(!context.mounted)return;
                      final credentials = await showDialog<Map<String, String>>(
                        context: context,
                        builder: (context) {
                          final emailController = TextEditingController(
                            text: user.email,
                          );
                          final passwordController = TextEditingController();
                          return AlertDialog(
                            backgroundColor: Colors.white,
                            title: const Text('Re-login Required'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Please re-enter your credentials to delete your account.',
                                ),
                                const SizedBox(height: AppPadding.small),
                                CustomTextField(controller: emailController),
                                const SizedBox(height: AppPadding.small),
                                CustomTextField(
                                  controller: passwordController,
                                  obscureText: true,
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(null),
                                child: Text(
                                  'Cancel',
                                  style: AppTextStyles.font14Black,
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).pop({
                                  'email': emailController.text,
                                  'password': passwordController.text,
                                }),
                                child: Text(
                                  'Login',
                                  style: AppTextStyles.font14Black,
                                ),
                              ),
                            ],
                          );
                        },
                      );

                      if (credentials == null) return;
                      try {
                        final credential = EmailAuthProvider.credential(
                          email: credentials['email']!,
                          password: credentials['password']!,
                        );
                        await user.reauthenticateWithCredential(credential);

                        await user.delete();
                        if(!context.mounted)return;

                        context.go(Routes.login);
                      } catch (e) {
                        if(!context.mounted)return;

                        Toasts.displayToast(
                          ErrorsHandle.getErrorMessage(context, e.toString()),
                        );
                      }
                    } else {
                      debugPrint('Error deleting account: ${e.message}');
                    }
                  } catch (e) {
                    debugPrint('Unexpected error: $e');
                  }
                },
                backgroundColor: AppColors.primary2,
                borderRadius: 12,
                textColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
