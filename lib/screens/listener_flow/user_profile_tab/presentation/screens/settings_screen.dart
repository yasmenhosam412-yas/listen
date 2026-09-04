import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/global/theme_cubit.dart';
import 'package:liste/core/monetization/premium_profile_card.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/session/app_session_reset.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/admin_flow/stories/story_admin_access.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/usecases/save_userdata_local_usecase.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_shell.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_state.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel userModel;

  const SettingsScreen({super.key, required this.userModel});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const int _maxCategories = 5;

  final _usernameController = TextEditingController();
  late TextEditingController _oldPassController;
  late TextEditingController _newPassController;
  late TextEditingController _confirmPassController;

  File? _imageFile;
  final _picker = ImagePicker();
  late final Set<String> _selectedCategories;
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.userModel.username;
    _oldPassController = TextEditingController();
    _newPassController = TextEditingController();
    _confirmPassController = TextEditingController();
    _selectedCategories = widget.userModel.listeningCategories.toSet();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _oldPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _imageFile = File(pickedFile.path));
    }
  }

  Future<void> _saveChanges() async {
    if (_usernameController.text.isNotEmpty) {
      context.read<ProfileBloc>().add(
        EditUserProfileEvent(
          uid: FirebaseAuth.instance.currentUser!.uid,
          username: _usernameController.text,
          image: _imageFile?.path ?? '',
        ),
      );
    } else {
      Toasts.displayToast(AppTexts.pleaseEnterUsername);
    }
  }

  void _toggleCategory(String name, bool selected) {
    setState(() {
      if (selected) {
        if (_selectedCategories.length >= _maxCategories) {
          Toasts.displayToast(AppTexts.totalSelectionLimit);
          return;
        }
        _selectedCategories.add(name);
      } else {
        _selectedCategories.remove(name);
      }
    });
  }

  void _saveCategories() {
    if (_selectedCategories.isEmpty) {
      Toasts.displayToast(AppTexts.selectCatOne);
      return;
    }
    if (_selectedCategories.length > _maxCategories) {
      Toasts.displayToast(AppTexts.totalSelectionLimit);
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    context.read<ProfileBloc>().add(
      UpdateFavouriteCategoriesEvent(
        uid: uid,
        categories: _selectedCategories.toList(),
      ),
    );
  }

  Future<void> _onCategoriesSaved(UserModel user) async {
    await sl<SaveUserDatalocalUseCase>().call(
      LocalUserDataEntity(
        uid: user.id.isNotEmpty
            ? user.id
            : (FirebaseAuth.instance.currentUser?.uid ?? ''),
        type: user.type.isNotEmpty ? user.type : UserType.listener.name,
        categories: user.listeningCategories,
      ),
    );
    if (!mounted) return;
    context.read<HomeBloc>().add(
      GetProfileCategoriesEvent(
        uid: FirebaseAuth.instance.currentUser!.uid,
        seed: user.listeningCategories,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_loggingOut,
      child: Theme(
        data: HomePageTheme.pageTheme(context),
        child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: Stack(
          children: [
            Positioned(
              top: -80,
              right: -40,
              child: IgnorePointer(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withValues(
                          alpha: HomePageTheme.isDark ? 0.2 : 0.14,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _SettingsAppBar(title: AppTexts.settings),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          HomeSectionHeader(title: AppTexts.premium),
                          const SizedBox(height: 12),
                          const PremiumProfileCard(),
                          const SizedBox(height: 28),
                          HomeSectionHeader(title: AppTexts.appearance),
                          const SizedBox(height: 12),
                          const _AppearanceCard(),
                          const SizedBox(height: 28),
                          HomeSectionHeader(title: AppTexts.changeProfileInfo),
                          const SizedBox(height: 18),
                          _ProfileCard(
                            imageFile: _imageFile,
                            networkImage: widget.userModel.image,
                            usernameController: _usernameController,
                            onPickImage: _pickImage,
                            onSave: _saveChanges,
                          ),
                          const SizedBox(height: 28),
                          HomeSectionHeader(title: AppTexts.interests),
                          const SizedBox(height: 18),
                          _InterestsCard(
                            selected: _selectedCategories,
                            onToggle: _toggleCategory,
                            onSave: _saveCategories,
                            onSaved: _onCategoriesSaved,
                          ),
                          const SizedBox(height: 28),
                          HomeSectionHeader(title: AppTexts.changePassword),
                          const SizedBox(height: 18),
                          _PasswordCard(
                            oldPassController: _oldPassController,
                            newPassController: _newPassController,
                            confirmPassController: _confirmPassController,
                          ),
                          const SizedBox(height: 28),
                          HomeSectionHeader(title: AppTexts.account),
                          const SizedBox(height: 12),
                          _AccountActionsCard(
                            showStoryAdmin: StoryAdminAccess.currentUserAllowed,
                            onStoryAdmin: () =>
                                context.push(Routes.adminStories),
                            onLogout: _handleLogout,
                            onDelete: _handleDeleteAccount,
                            loggingOut: _loggingOut,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_loggingOut)
              const ModalBarrier(
                dismissible: false,
                color: Color(0x66000000),
              ),
            if (_loggingOut)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 22,
                  ),
                  decoration: BoxDecoration(
                    color: HomePageTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: AppColors.primary2,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppTexts.pleaseWait,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (_loggingOut) return;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => _SettingsDialog(
        title: AppTexts.confirmLogout,
        message: AppTexts.confirmLogoutMessage,
        confirmLabel: AppTexts.logout,
        confirmColor: AppColors.primary2,
      ),
    );
    if (shouldLogout != true) return;
    if (!mounted) return;
    setState(() => _loggingOut = true);
    try {
      await AppSessionReset.logout(context);
      if (!mounted) return;
      context.go(Routes.login);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loggingOut = false);
      Toasts.displayToast(AppTexts.unexpectedError);
    }
  }

  Future<void> _handleDeleteAccount() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => _SettingsDialog(
        title: AppTexts.confirmDeletion,
        message: AppTexts.confirmDeletionMessage,
        confirmLabel: AppTexts.delete,
        confirmColor: Colors.redAccent,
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
              backgroundColor: HomePageTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                AppTexts.reLoginRequired,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppTexts.reLoginRequiredMessage,
                    style: TextStyle(color: HomePageTheme.inkMuted),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(controller: emailController),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: passwordController,
                    obscureText: true,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(null),
                  child: Text(
                    AppTexts.cancel,
                    style: TextStyle(color: HomePageTheme.inkMuted),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop({
                    'email': emailController.text,
                    'password': passwordController.text,
                  }),
                  child: Text(
                    AppTexts.login,
                    style: const TextStyle(
                      color: AppColors.primary2,
                      fontWeight: FontWeight.w700,
                    ),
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
          if (!mounted) return;
          AppSessionReset.dispatchBlocResets(context);
          await AppSessionReset.clearLocalCaches();
          if (!mounted) return;
          context.go(Routes.login);
        } catch (err) {
          if (!mounted) return;
          Toasts.displayToast(
            ErrorsHandle.getErrorMessage(context, err.toString()),
          );
        }
      }
    } catch (e) {
      debugPrint('Error: $e');
    }
  }
}

class _SettingsAppBar extends StatelessWidget {
  const _SettingsAppBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: HomePageTheme.isDark ? 0.22 : 0.04,
            ),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _SettingsCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.18),
                  AppColors.primary2.withValues(alpha: 0.12),
                ],
              ),
            ),
            child: Icon(
              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: AppColors.primary2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppTexts.darkMode,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
          Switch.adaptive(
            value: isDark,
            activeThumbColor: AppColors.primary2,
            onChanged: (value) {
              context.read<ThemeCubit>().toggleTheme(value);
            },
          ),
        ],
      ),
    );
  }
}

class _InterestsCard extends StatelessWidget {
  const _InterestsCard({
    required this.selected,
    required this.onToggle,
    required this.onSave,
    required this.onSaved,
  });

  final Set<String> selected;
  final void Function(String name, bool selected) onToggle;
  final VoidCallback onSave;
  final Future<void> Function(UserModel user) onSaved;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppTexts.editInterestsHint,
            style: TextStyle(
              fontSize: 13,
              height: 1.3,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ListeningCategory.values.map((cat) {
              final isSelected = selected.contains(cat.name);
              return FilterChip(
                label: Text(cat.displayName),
                selected: isSelected,
                showCheckmark: false,
                onSelected: (value) => onToggle(cat.name, value),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : HomePageTheme.inkPrimary,
                ),
                selectedColor: AppColors.primary,
                backgroundColor: HomePageTheme.canvas,
                side: BorderSide(
                  color: isSelected
                      ? AppColors.primary
                      : HomePageTheme.hairline,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              '${selected.length}/5',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ),
          const SizedBox(height: 12),
          BlocConsumer<ProfileBloc, ProfileState>(
            listenWhen: (previous, current) =>
                previous.categoriesEditState != current.categoriesEditState,
            listener: (context, state) async {
              if (state.categoriesEditState == RequestState.loaded &&
                  state.userModel != null) {
                await onSaved(state.userModel!);
                if (!context.mounted) return;
                Toasts.displayToast(AppTexts.interestsUpdated);
              } else if (state.categoriesEditState == RequestState.error &&
                  state.error != null &&
                  state.error!.isNotEmpty) {
                Toasts.displayToast(
                  ErrorsHandle.getErrorMessage(context, state.error.toString()),
                );
              }
            },
            builder: (context, state) {
              final isLoading =
                  state.categoriesEditState == RequestState.loading;
              return AuthGradientButton(
                label: isLoading ? AppTexts.saving : AppTexts.saveChanges,
                onPressed: isLoading ? null : onSave,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.imageFile,
    required this.networkImage,
    required this.usernameController,
    required this.onPickImage,
    required this.onSave,
  });

  final File? imageFile;
  final String networkImage;
  final TextEditingController usernameController;
  final VoidCallback onPickImage;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.18),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 54,
                    backgroundColor: HomePageTheme.canvas,
                    child: ClipOval(
                      child: imageFile != null
                          ? Image.file(
                              imageFile!,
                              height: 108,
                              width: 108,
                              fit: BoxFit.cover,
                            )
                          : CachedNetworkImage(
                              imageUrl: networkImage,
                              height: 108,
                              width: 108,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  Container(color: HomePageTheme.canvas),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.person_rounded,
                                size: 48,
                                color: AppColors.primary2,
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: onPickImage,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primary2],
                        ),
                        border: Border.all(
                          color: HomePageTheme.surface,
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            AppTexts.username,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          CustomTextField(
            controller: usernameController,
            hintText: AppTexts.username,
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
          const SizedBox(height: 16),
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
              final isLoading = state.profileEditState == RequestState.loading;
              return AuthGradientButton(
                label: isLoading ? AppTexts.saving : AppTexts.saveChanges,
                onPressed: isLoading ? null : onSave,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PasswordCard extends StatelessWidget {
  const _PasswordCard({
    required this.oldPassController,
    required this.newPassController,
    required this.confirmPassController,
  });

  final TextEditingController oldPassController;
  final TextEditingController newPassController;
  final TextEditingController confirmPassController;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FieldLabel(AppTexts.oldPassword),
          const SizedBox(height: 8),
          CustomTextField(
            controller: oldPassController,
            hintText: '••••••••',
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline_rounded),
          ),
          const SizedBox(height: 14),
          _FieldLabel(AppTexts.newPassword),
          const SizedBox(height: 8),
          CustomTextField(
            controller: newPassController,
            hintText: '••••••••',
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline_rounded),
          ),
          const SizedBox(height: 14),
          _FieldLabel(AppTexts.confirmNewPassword),
          const SizedBox(height: 8),
          CustomTextField(
            controller: confirmPassController,
            hintText: '••••••••',
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline_rounded),
          ),
          const SizedBox(height: 16),
          BlocConsumer<ProfileBloc, ProfileState>(
            listenWhen: (previous, current) =>
                previous.profileEditPassState != current.profileEditPassState,
            listener: (context, state) {
              if (state.profileEditPassState == RequestState.loaded) {
                Toasts.displayToast(AppTexts.passwordChangedSuccessfully);
                oldPassController.clear();
                newPassController.clear();
                confirmPassController.clear();
              } else if (state.profileEditPassState == RequestState.error &&
                  state.error != null &&
                  state.error!.isNotEmpty) {
                Toasts.displayToast(
                  ErrorsHandle.getErrorMessage(context, state.error.toString()),
                );
              }
            },
            builder: (context, state) {
              final isLoading =
                  state.profileEditPassState == RequestState.loading;

              return AuthGradientButton(
                label: isLoading
                    ? AppTexts.pleaseWait
                    : AppTexts.updatePassword,
                onPressed: isLoading
                    ? null
                    : () {
                        if (newPassController.text.isNotEmpty &&
                            oldPassController.text.isNotEmpty &&
                            confirmPassController.text.isNotEmpty) {
                          if (newPassController.text ==
                              confirmPassController.text) {
                            context.read<ProfileBloc>().add(
                              ChangePassEvent(
                                oldpass: oldPassController.text,
                                newpass: newPassController.text,
                              ),
                            );
                          } else {
                            Toasts.displayToast(AppTexts.passwordsDoNotMatch);
                          }
                        } else {
                          Toasts.displayToast(AppTexts.pleaseEnterAllFields);
                        }
                      },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: HomePageTheme.inkMuted,
      ),
    );
  }
}

class _AccountActionsCard extends StatelessWidget {
  const _AccountActionsCard({
    required this.onLogout,
    required this.onDelete,
    required this.onStoryAdmin,
    required this.showStoryAdmin,
    this.loggingOut = false,
  });

  final VoidCallback onLogout;
  final VoidCallback onDelete;
  final VoidCallback onStoryAdmin;
  final bool showStoryAdmin;
  final bool loggingOut;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: Column(
        children: [
          _ActionRow(
            icon: Icons.logout_rounded,
            title: loggingOut ? AppTexts.pleaseWait : AppTexts.logout,
            color: HomePageTheme.inkPrimary,
            onTap: loggingOut ? null : onLogout,
            loading: loggingOut,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: HomePageTheme.hairline, height: 1),
          ),
          _ActionRow(
            icon: Icons.delete_forever_rounded,
            title: AppTexts.deleteAccount,
            color: Colors.redAccent,
            onTap: loggingOut ? null : onDelete,
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: color,
                ),
              ),
            ),
            if (loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.primary2,
                ),
              )
            else
              Icon(Icons.chevron_right_rounded, color: HomePageTheme.inkMuted),
          ],
        ),
      ),
    );
  }
}

class _SettingsDialog extends StatelessWidget {
  const _SettingsDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.confirmColor,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final Color confirmColor;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: HomePageTheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: HomePageTheme.inkPrimary,
        ),
      ),
      content: Text(message, style: TextStyle(color: HomePageTheme.inkMuted)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            AppTexts.cancel,
            style: TextStyle(color: HomePageTheme.inkMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            confirmLabel,
            style: TextStyle(color: confirmColor, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
