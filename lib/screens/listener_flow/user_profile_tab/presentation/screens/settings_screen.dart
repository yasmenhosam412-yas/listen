import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/widgets/coach_picker.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/global/theme_cubit.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/session/app_session_reset.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/domain/entities/local_user_data_entity.dart';
import 'package:liste/screens/auth/domain/usecases/save_userdata_local_usecase.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_shell.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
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
  late String _selectedCoachId;
  bool _loggingOut = false;
  bool _savingCoach = false;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.userModel.username;
    _oldPassController = TextEditingController();
    _newPassController = TextEditingController();
    _confirmPassController = TextEditingController();
    _selectedCategories = widget.userModel.listeningCategories.toSet();
    _selectedCoachId = widget.userModel.coachId.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedCoachId.isNotEmpty) return;
      final fromCubit = context.read<CoachCubit>().state.coachId.trim();
      if (fromCubit.isNotEmpty) {
        setState(() => _selectedCoachId = fromCubit);
      }
    });
  }

  Future<void> _saveCoach() async {
    if (_selectedCoachId.isEmpty) {
      Toasts.displayToast(AppTexts.coachPickRequired);
      return;
    }
    setState(() => _savingCoach = true);
    await context.read<CoachCubit>().selectCoach(_selectedCoachId);
    if (!mounted) return;
    setState(() => _savingCoach = false);
    Toasts.displayToast(AppTexts.coachUpdated);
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
                top: -90,
                right: -50,
                child: IgnorePointer(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primary.withValues(
                            alpha: HomePageTheme.isDark ? 0.22 : 0.16,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 40,
                left: -80,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.primary2.withValues(
                            alpha: HomePageTheme.isDark ? 0.16 : 0.1,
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
                    const _SettingsAppBar(),
                    Expanded(
                      child: CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                _IdentityHero(
                                  imageFile: _imageFile,
                                  networkImage: widget.userModel.image,
                                  usernameController: _usernameController,
                                  email: widget.userModel.email,
                                  onPickImage: _pickImage,
                                ),
                                const SizedBox(height: 22),
                                _SettingsSection(
                                  title: AppTexts.appearance,
                                  child: const _AppearanceCard(),
                                ),
                                const SizedBox(height: 22),
                                _SettingsSection(
                                  title: AppTexts.changeProfileInfo,
                                  child: _ProfileCard(
                                    usernameController: _usernameController,
                                    onSave: _saveChanges,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _SettingsSection(
                                  title: AppTexts.interests,
                                  trailing: Text(
                                    '${_selectedCategories.length}/$_maxCategories',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: HomePageTheme.inkMuted,
                                    ),
                                  ),
                                  child: _InterestsCard(
                                    selected: _selectedCategories,
                                    onToggle: _toggleCategory,
                                    onSave: _saveCategories,
                                    onSaved: _onCategoriesSaved,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _SettingsSection(
                                  title: AppTexts.coachSectionTitle,
                                  child: _CoachCard(
                                    selectedId: _selectedCoachId,
                                    saving: _savingCoach,
                                    onSelected: (id) =>
                                        setState(() => _selectedCoachId = id),
                                    onSave: _saveCoach,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _SettingsSection(
                                  title: AppTexts.changePassword,
                                  child: _PasswordCard(
                                    oldPassController: _oldPassController,
                                    newPassController: _newPassController,
                                    confirmPassController:
                                        _confirmPassController,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _SettingsSection(
                                  title: AppTexts.account,
                                  child: _AccountActionsCard(
                                    onLogout: _handleLogout,
                                    onDelete: _handleDeleteAccount,
                                    loggingOut: _loggingOut,
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ],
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
                      borderRadius: BorderRadius.circular(
                        HomePageTheme.radiusLg,
                      ),
                      boxShadow: HomePageTheme.heroShadow,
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
                borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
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
  const _SettingsAppBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 16, 8),
      child: Row(
        children: [
          Material(
            color: HomePageTheme.surface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.pop(),
              child: Ink(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: HomePageTheme.hairline),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            AppTexts.settings,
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

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: child,
    );
  }
}

class _IdentityHero extends StatelessWidget {
  const _IdentityHero({
    required this.imageFile,
    required this.networkImage,
    required this.usernameController,
    required this.email,
    required this.onPickImage,
  });

  final File? imageFile;
  final String networkImage;
  final TextEditingController usernameController;
  final String email;
  final VoidCallback onPickImage;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: onPickImage,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: HomePageTheme.surfaceMuted,
                    child: ClipOval(
                      child: imageFile != null
                          ? Image.file(
                              imageFile!,
                              height: 80,
                              width: 80,
                              fit: BoxFit.cover,
                            )
                          : CachedNetworkImage(
                              imageUrl: networkImage,
                              height: 80,
                              width: 80,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  Container(color: HomePageTheme.surfaceMuted),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.person_rounded,
                                size: 36,
                                color: AppColors.primary2,
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primary2],
                      ),
                      border: Border.all(
                        color: HomePageTheme.surface,
                        width: 2.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ListenableBuilder(
              listenable: usernameController,
              builder: (context, _) {
                final name = usernameController.text.trim().isEmpty
                    ? widgetEmailFallback
                    : usernameController.text.trim();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String get widgetEmailFallback =>
      email.isNotEmpty ? email : AppTexts.username;
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: _ThemeTile(
            selected: !isDark,
            icon: Icons.light_mode_rounded,
            label: AppTexts.lightMode,
            onTap: () => _setTheme(context, dark: false),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ThemeTile(
            selected: isDark,
            icon: Icons.dark_mode_rounded,
            label: AppTexts.darkMode,
            onTap: () => _setTheme(context, dark: true),
          ),
        ),
      ],
    );
  }

  void _setTheme(BuildContext context, {required bool dark}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark == dark) return;
    HapticFeedback.selectionClick();
    context.read<ThemeCubit>().toggleTheme(dark);
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(
                    alpha: HomePageTheme.isDark ? 0.18 : 0.12,
                  )
                : HomePageTheme.surface,
            borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
            border: Border.all(
              color: selected ? AppColors.primary : HomePageTheme.hairline,
              width: selected ? 1.6 : 1,
            ),
            boxShadow: selected ? const [] : HomePageTheme.cardShadow,
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? AppColors.primary
                      : HomePageTheme.surfaceMuted,
                ),
                child: Icon(
                  icon,
                  color: selected ? Colors.white : HomePageTheme.inkMuted,
                  size: 22,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: selected
                      ? AppColors.primary2
                      : HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
        ),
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
              height: 1.35,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ListeningCategory.values.map((cat) {
              final isSelected = selected.contains(cat.name);
              return _InterestChip(
                label: cat.displayName,
                selected: isSelected,
                onTap: () => onToggle(cat.name, !isSelected),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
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

class _CoachCard extends StatelessWidget {
  const _CoachCard({
    required this.selectedId,
    required this.saving,
    required this.onSelected,
    required this.onSave,
  });

  final String selectedId;
  final bool saving;
  final ValueChanged<String> onSelected;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CoachPicker(
            selectedId: selectedId.isEmpty ? null : selectedId,
            onSelected: onSelected,
            compact: true,
          ),
          const SizedBox(height: 8),
          AuthGradientButton(
            label: saving ? AppTexts.saving : AppTexts.saveChanges,
            onPressed: saving ? null : onSave,
          ),
        ],
      ),
    );
  }
}

class _InterestChip extends StatelessWidget {
  const _InterestChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : HomePageTheme.surfaceMuted,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : HomePageTheme.hairline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : HomePageTheme.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.usernameController,
    required this.onSave,
  });

  final TextEditingController usernameController;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FieldLabel(AppTexts.username),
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
    this.loggingOut = false,
  });

  final VoidCallback onLogout;
  final VoidCallback onDelete;
  final bool loggingOut;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
      borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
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
              Icon(
                Icons.chevron_right_rounded,
                color: HomePageTheme.inkMuted,
              ),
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
      ),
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
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            confirmLabel,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
