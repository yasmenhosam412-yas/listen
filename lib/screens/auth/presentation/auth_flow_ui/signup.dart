import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_regex.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_shell.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';
import 'package:lottie/lottie.dart';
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
  File? _profileImage;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool isTalker = false;

  bool get _hasEnteredAnyData {
    return email.text.trim().isNotEmpty ||
        pass.text.isNotEmpty ||
        confirmPass.text.isNotEmpty ||
        username.text.trim().isNotEmpty ||
        _selectedCategories.isNotEmpty ||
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
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(AppTexts.signupExitTitle),
        content: Text(AppTexts.signupExitMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppTexts.signupStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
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

    context.read<AuthBloc>().add(
      SignupEvent(
        userName: username.text.trim(),
        email: email.text.trim(),
        pass: pass.text,
        confirmPass: confirmPass.text,
        type: isTalker ? UserType.talker.name : UserType.listener.name,
        favouriteCategories: _selectedCategories.toList(),
        image: _profileImage?.path,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: isDark
                            ? Colors.white12
                            : AppColors.primary.withValues(alpha: 0.1),
                        backgroundImage: _profileImage != null
                            ? FileImage(_profileImage!)
                            : null,
                        child: _profileImage == null
                            ? Icon(
                                Icons.person_outline_rounded,
                                size: 42,
                                color: isDark
                                    ? Colors.white54
                                    : AppColors.primary,
                              )
                            : null,
                      ),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.primary2],
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppPadding.large),
              CustomTextField(
                controller: username,
                hintText: AppTexts.enterYourUserName,
                prefixIcon: const Icon(Icons.person_outline),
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
                prefixIcon: const Icon(Icons.email_outlined),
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
                prefixIcon: const Icon(Icons.lock_outline),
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
                prefixIcon: const Icon(Icons.lock_outline),
                obscureText: true,
                textInputAction: TextInputAction.done,
                validator: (value) {
                  if (value != pass.text) {
                    return AppTexts.passwordsDoNotMatch;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppPadding.large),
              Text(
                AppTexts.selectRole,
                style: (isDark
                        ? AppTextStyles.font14White
                        : AppTextStyles.font14Black)
                    .copyWith(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 10),
              _RoleSelector(
                isTalker: isTalker,
                onChanged: (talker) => setState(() => isTalker = talker),
              ),
              const SizedBox(height: AppPadding.large),
              Text(
                AppTexts.selectCat,
                style: (isDark
                        ? AppTextStyles.font14White
                        : AppTextStyles.font14Black)
                    .copyWith(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ListeningCategory.values.map((cat) {
                  final selected = _selectedCategories.contains(cat.name);
                  return FilterChip(
                    label: Text(cat.displayName),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _selectedCategories.add(cat.name);
                        } else {
                          _selectedCategories.remove(cat.name);
                        }
                      });
                    },
                    labelStyle: AppTextStyles.font14White.copyWith(
                      fontSize: 12,
                      color: selected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                    selectedColor: AppColors.primary,
                    backgroundColor:
                        isDark ? Colors.white10 : Colors.white.withValues(alpha: 0.85),
                    side: BorderSide(
                      color: selected
                          ? AppColors.primary
                          : (isDark ? Colors.white24 : Colors.black12),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  );
                }).toList(),
              ),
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
                  if (state.requestState == RequestState.loading) {
                    return SizedBox(
                      height: 120,
                      child: Lottie.asset(AppImages.loading),
                    );
                  }

                  return AuthGradientButton(
                    label: AppTexts.signup,
                    onPressed: _submit,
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

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({
    required this.isTalker,
    required this.onChanged,
  });

  final bool isTalker;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RoleTab(
              label: UserType.listener.name,
              selected: !isTalker,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _RoleTab(
              label: UserType.talker.name,
              selected: isTalker,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleTab extends StatelessWidget {
  const _RoleTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: selected
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.primary2],
              )
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyles.font14White.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected
                    ? Colors.white
                    : (Theme.of(context).brightness == Brightness.dark
                        ? Colors.white70
                        : Colors.black54),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
