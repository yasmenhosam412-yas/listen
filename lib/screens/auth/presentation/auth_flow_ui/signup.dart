import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/coach/widgets/coach_picker.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_regex.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_form_widgets.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_role_selector.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_shell.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';
import 'package:path_provider/path_provider.dart';

class Signup extends StatefulWidget {
  const Signup({super.key});

  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  final TextEditingController email = TextEditingController();
  final TextEditingController pass = TextEditingController();
  final TextEditingController confirmPass = TextEditingController();
  final TextEditingController username = TextEditingController();

  final Set<String> _selectedCategories = {};
  String? _selectedCoachId;
  File? _profileImage;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  UserType selectedRole = UserType.listener;

  bool get _hasEnteredAnyData {
    return email.text.trim().isNotEmpty ||
        pass.text.isNotEmpty ||
        confirmPass.text.isNotEmpty ||
        username.text.trim().isNotEmpty ||
        _selectedCategories.isNotEmpty ||
        _selectedCoachId != null ||
        _profileImage != null;
  }

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    confirmPass.dispose();
    username.dispose();
    super.dispose();
  }

  Future<bool> _confirmAbandonSignup() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? const Color(0xFF0F1724) : Colors.white,
        title: Text(
          AppTexts.signupExitTitle,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        content: Text(
          AppTexts.signupExitMessage,
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.black54,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppTexts.signupStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: Text(AppTexts.signupExitToLogin),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _handleBackOrExit() async {
    if (!mounted) return;
    if (!_hasEnteredAnyData) {
      context.pop();
      return;
    }
    if (await _confirmAbandonSignup() && mounted) {
      context.pop();
    }
  }

  Future<void> _onTapLoginInstead() async {
    if (!mounted) return;
    if (_hasEnteredAnyData) {
      if (await _confirmAbandonSignup() && mounted) {
        context.pop();
      }
      return;
    }
    context.pop();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (pickedFile == null) return;

    try {
      final bytes = await pickedFile.readAsBytes();
      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      setState(() => _profileImage = file);
    } catch (_) {
      if (!mounted) return;
      setState(() => _profileImage = File(pickedFile.path));
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategories.isEmpty) {
      Toasts.displayToast(AppTexts.selectCat);
      return;
    }
    if (selectedRole == UserType.listener &&
        (_selectedCoachId == null || _selectedCoachId!.isEmpty)) {
      Toasts.displayToast(AppTexts.coachPickRequired);
      return;
    }

    context.read<AuthBloc>().add(
      SignupEvent(
        userName: username.text.trim(),
        email: email.text.trim(),
        pass: pass.text,
        confirmPass: confirmPass.text,
        type: selectedRole.name,
        favouriteCategories: _selectedCategories.toList(),
        image: _profileImage?.path,
        coachId: _selectedCoachId ?? '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackOrExit();
      },
      child: AuthShell(
        title: AppTexts.welcomeSignup,
        subtitle: AppTexts.chooseRoleCategories,
        accent: AppColors.primary,
        accentSecondary: AppColors.primary2,
        heroIcon: Icons.person_add_alt_1_rounded,
        onBack: _handleBackOrExit,
        footer: AuthLinkRow(
          prompt: AppTexts.haveAccountAlready,
          actionLabel: AppTexts.login,
          onTap: _onTapLoginInstead,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthProfilePicker(
                image: _profileImage,
                onTap: _pickImage,
              ),
              const SizedBox(height: AppPadding.xlarge),
              AuthFormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthSectionHeader(
                      label: AppTexts.enterYourUserName,
                      icon: Icons.person_outline_rounded,
                    ),
                    CustomTextField(
                      controller: username,
                      hintText: AppTexts.enterYourUserName,
                      prefixIcon: Icon(
                        Icons.person_outline,
                        color: AppColors.primary.withValues(alpha: 0.8),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppTexts.validatorNameRequired;
                        }
                        if (value.length < 3 || value.length > 16) {
                          return AppTexts.validatorNameInvalid;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppPadding.medium),
                    CustomTextField(
                      controller: email,
                      hintText: AppTexts.enterYourEmail,
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        color: AppColors.primary.withValues(alpha: 0.8),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppTexts.validatorEmailRequired;
                        }
                        if (!AppRegex.email.hasMatch(value)) {
                          return AppTexts.validatorEmailInvalid;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppPadding.medium),
                    CustomTextField(
                      controller: pass,
                      hintText: AppTexts.enterYourPass,
                      prefixIcon: Icon(
                        Icons.lock_outline,
                        color: AppColors.primary.withValues(alpha: 0.8),
                      ),
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppTexts.validatorPassRequired;
                        }
                        if (!AppRegex.password.hasMatch(value)) {
                          return AppTexts.validatorPassInvalid;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppPadding.medium),
                    CustomTextField(
                      controller: confirmPass,
                      hintText: AppTexts.enterYourConfirmPass,
                      prefixIcon: Icon(
                        Icons.lock_outline,
                        color: AppColors.primary.withValues(alpha: 0.8),
                      ),
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        if (value != pass.text) {
                          return AppTexts.passwordsDoNotMatch;
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPadding.large),
              AuthFormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthSectionHeader(
                      label: AppTexts.selectRole,
                      icon: Icons.badge_outlined,
                    ),
                    AuthRoleSelector(
                      selected: selectedRole,
                      onChanged: (role) => setState(() => selectedRole = role),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPadding.large),
              AuthFormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthSectionHeader(
                      label: AppTexts.selectCat,
                      icon: Icons.interests_outlined,
                    ),
                    AuthInfoBanner(
                      message: AppTexts.selectCatOne,
                      icon: Icons.tips_and_updates_outlined,
                    ),
                    const SizedBox(height: AppPadding.medium),
                    AuthCategoryChips(
                      selected: _selectedCategories,
                      onToggle: (cat, value) {
                        setState(() {
                          if (value) {
                            _selectedCategories.add(cat.name);
                          } else {
                            _selectedCategories.remove(cat.name);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
              if (selectedRole == UserType.listener) ...[
                const SizedBox(height: AppPadding.large),
                AuthFormCard(
                  child: CoachPicker(
                    selectedId: _selectedCoachId,
                    onSelected: (id) => setState(() => _selectedCoachId = id),
                  ),
                ),
              ],
              const SizedBox(height: AppPadding.xlarge),
              BlocConsumer<AuthBloc, AuthState>(
                listener: (context, state) {
                  switch (state.requestState) {
                    case RequestState.loaded:
                      context.go(Routes.login);
                    case RequestState.error:
                      Toasts.displayToast(
                        ErrorsHandle.getErrorMessage(context, state.error),
                      );
                    default:
                      break;
                  }
                },
                builder: (context, state) {
                  final isLoading = state.requestState == RequestState.loading;

                  return AuthGradientButton(
                    label: AppTexts.signup,
                    icon: Icons.check_rounded,
                    isLoading: isLoading,
                    onPressed: isLoading ? null : _submit,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
