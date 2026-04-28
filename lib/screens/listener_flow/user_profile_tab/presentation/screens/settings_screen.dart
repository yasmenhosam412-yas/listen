import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/global/theme_cubit.dart';
import 'package:liste/core/session/app_session_reset.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';

import '../../../../../core/errors/errors_handle.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/app_colors.dart';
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
      Toasts.displayToast(AppTexts.pleaseEnterUsername);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          AppTexts.settings,
          style: theme.appBarTheme.titleTextStyle?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : Colors.black,
            size: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(context, AppTexts.appearance),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: ListTile(
                  leading: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: AppColors.primary2,
                  ),
                  title: Text(
                    AppTexts.darkMode,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Switch(
                    value: isDark,
                    activeThumbColor: AppColors.primary2,
                    onChanged: (value) {
                      context.read<ThemeCubit>().toggleTheme(value);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 32),
              _buildSectionTitle(context, AppTexts.changeProfileInfo),
              const SizedBox(height: 20),
              Center(
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 65,
                        backgroundColor:
                            isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                        child: ClipOval(
                          child: _imageFile != null
                              ? Image.file(
                                  _imageFile!,
                                  height: 130,
                                  width: 130,
                                  fit: BoxFit.cover,
                                )
                              : CachedNetworkImage(
                                  imageUrl: widget.userModel.image,
                                  height: 130,
                                  width: 130,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: isDark
                                        ? Colors.grey.shade800
                                        : Colors.grey.shade100,
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Icon(
                                        Icons.person,
                                        size: 60,
                                        color: AppColors.primary2,
                                      ),
                                ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 4,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: AppColors.primary2,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              _buildInputLabel(context, AppTexts.username),
              const SizedBox(height: 8),
              _buildTextFieldContainer(
                context,
                CustomTextField(
                  controller: _usernameController,
                  hintText: AppTexts.username,
                ),
              ),
              const SizedBox(height: 24),
              BlocConsumer<ProfileBloc, ProfileState>(
                listenWhen: (previous, current) =>
                    previous.profileEditState != current.profileEditState,
                listener: (context, state) {
                  if (state.profileEditState == RequestState.loaded) {
                    Toasts.displayToast(AppTexts.profileChangedSuccessfully);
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
                    height: 55,
                    child: CustomElevatedButton(
                      text: isLoading ? AppTexts.saving : AppTexts.saveChanges,
                      onPressed: isLoading ? null : _saveChanges,
                      backgroundColor: AppColors.primary2,
                    ),
                  );
                },
              ),
              const SizedBox(height: 48),
              _buildSectionTitle(context, AppTexts.changePassword),
              const SizedBox(height: 24),
              _buildInputLabel(context, AppTexts.oldPassword),
              const SizedBox(height: 8),
              _buildTextFieldContainer(
                context,
                CustomTextField(
                  controller: _oldPassController,
                  hintText: "••••••••",
                  obscureText: true,
                ),
              ),
              const SizedBox(height: 16),
              _buildInputLabel(context, AppTexts.newPassword),
              const SizedBox(height: 8),
              _buildTextFieldContainer(
                context,
                CustomTextField(
                  controller: _newPassController,
                  hintText: "••••••••",
                  obscureText: true,
                ),
              ),
              const SizedBox(height: 16),
              _buildInputLabel(context, AppTexts.confirmNewPassword),
              const SizedBox(height: 8),
              _buildTextFieldContainer(
                context,
                CustomTextField(
                  controller: _confirmPassController,
                  hintText: "••••••••",
                  obscureText: true,
                ),
              ),
              const SizedBox(height: 24),
              BlocConsumer<ProfileBloc, ProfileState>(
                listenWhen: (previous, current) =>
                    previous.profileEditPassState !=
                    current.profileEditPassState,
                listener: (context, state) {
                  if (state.profileEditPassState == RequestState.loaded) {
                    Toasts.displayToast(AppTexts.passwordChangedSuccessfully);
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
                    height: 55,
                    child: CustomElevatedButton(
                      text: isLoading
                          ? AppTexts.pleaseWait
                          : AppTexts.updatePassword,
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
                                Toasts.displayToast(
                                  AppTexts.pleaseEnterAllFields,
                                );
                                return;
                              }
                            },
                      backgroundColor: AppColors.primary2,
                    ),
                  );
                },
              ),
              const SizedBox(height: 60),
              const Divider(),
              const SizedBox(height: 24),
              _buildDangerZone(context),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
    );
  }

  Widget _buildInputLabel(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white70
                : Colors.black54,
          ),
    );
  }

  Widget _buildTextFieldContainer(BuildContext context, Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }

  Widget _buildDangerZone(BuildContext context) {
    return Column(
      children: [
        _buildListTile(
          context: context,
          title: AppTexts.logout,
          icon: Icons.logout_rounded,
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black87,
          onTap: _handleLogout,
        ),
        const SizedBox(height: 12),
        _buildListTile(
          context: context,
          title: AppTexts.deleteAccount,
          icon: Icons.delete_forever_rounded,
          color: Colors.redAccent,
          onTap: _handleDeleteAccount,
        ),
      ],
    );
  }

  Widget _buildListTile({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: Colors.grey,
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppTexts.confirmLogout,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(AppTexts.confirmLogoutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppTexts.cancel, style: const TextStyle(color: Colors.grey)),
          ),
          CustomElevatedButton(
            text: AppTexts.logout,
            onPressed: () => Navigator.of(context).pop(true),
            backgroundColor: AppColors.primary2,
          ),
        ],
      ),
    );
    if (shouldLogout != true) return;
    if (!mounted) return;
    AppSessionReset.dispatchBlocResets(context);
    await AppSessionReset.clearLocalCaches();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    context.go(Routes.login);
  }

  Future<void> _handleDeleteAccount() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppTexts.confirmDeletion,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(AppTexts.confirmDeletionMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppTexts.cancel, style: const TextStyle(color: Colors.grey)),
          ),
          CustomElevatedButton(
            text: AppTexts.delete,
            onPressed: () => Navigator.of(context).pop(true),
            backgroundColor: Colors.redAccent,
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await user.delete();
      if (!mounted) return;
      AppSessionReset.dispatchBlocResets(context);
      await AppSessionReset.clearLocalCaches();
      if (!mounted) return;
      context.go(Routes.login);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        if (!mounted) return;
        final credentials = await showDialog<Map<String, String>>(
          context: context,
          builder: (context) {
            final emailController = TextEditingController(text: user.email);
            final passwordController = TextEditingController();
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(AppTexts.reLoginRequired),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppTexts.reLoginRequiredMessage),
                  const SizedBox(height: 16),
                  _buildTextFieldContainer(
                    context,
                    CustomTextField(controller: emailController),
                  ),
                  const SizedBox(height: 12),
                  _buildTextFieldContainer(
                    context,
                    CustomTextField(
                      controller: passwordController,
                      obscureText: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(null),
                  child: Text(
                    AppTexts.cancel,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
                CustomElevatedButton(
                  onPressed: () => Navigator.of(context).pop({
                    'email': emailController.text,
                    'password': passwordController.text,
                  }),
                  text: AppTexts.login,
                  backgroundColor: AppColors.primary2,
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
          if (!mounted) return;
          AppSessionReset.dispatchBlocResets(context);
          await AppSessionReset.clearLocalCaches();
          if (!mounted) return;
          context.go(Routes.login);
        } catch (e) {
          if (!mounted) return;
          Toasts.displayToast(
            ErrorsHandle.getErrorMessage(context, e.toString()),
          );
        }
      }
    } catch (e) {
      debugPrint('Error: $e');
    }
  }
}
