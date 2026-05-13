import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/build_header.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_images.dart';
import '../../../../core/utils/app_regex.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../../../core/utils/app_texts.dart';
import '../../../../core/utils/bloc_enum.dart';
import '../../../../core/utils/enums.dart';
import '../../../../core/utils/paddings.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/section_title.dart';

class Signup extends StatefulWidget {
  const Signup({super.key});

  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  final TextEditingController email = TextEditingController();
  final TextEditingController pass = TextEditingController();
  final TextEditingController confirmPass = TextEditingController();
  final TextEditingController username = TextEditingController();

  final Set<String> _selectedCategories = {};
  File? _profileImage;

  final GlobalKey<FormState> _formKeyStep1 = GlobalKey<FormState>();
  final GlobalKey<FormState> _formKeyStep3 = GlobalKey<FormState>();
  bool isTalker = false;

  bool get _hasEnteredAnyData {
    return email.text.trim().isNotEmpty ||
        pass.text.isNotEmpty ||
        confirmPass.text.isNotEmpty ||
        username.text.trim().isNotEmpty ||
        _selectedCategories.isNotEmpty ||
        _profileImage != null;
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

  /// System back / AppBar: previous step, or confirm exit on step 0.
  Future<void> _handleBackOrExit() async {
    if (!mounted) return;
    if (_currentStep > 0) {
      _previousStep();
      return;
    }
    if (!_hasEnteredAnyData) {
      context.pop();
      return;
    }
    if (await _confirmAbandonSignup() && mounted) {
      context.pop();
    }
  }

  /// "Already have account" — never silently skips unfinished steps.
  Future<void> _onTapLoginInstead() async {
    if (!mounted) return;
    if (_currentStep > 0 || _hasEnteredAnyData) {
      if (await _confirmAbandonSignup() && mounted) {
        context.pop();
      }
      return;
    }
    context.pop();
  }

  Widget _loginInsteadFooter() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: GestureDetector(
        onTap: _onTapLoginInstead,
        child: Text.rich(
          TextSpan(
            style: isDark
                ? AppTextStyles.font14White
                : AppTextStyles.font14Black,
            children: [
              TextSpan(text: AppTexts.haveAccountAlready),
              TextSpan(
                text: ' ${AppTexts.login}',
                style:
                    (isDark
                            ? AppTextStyles.font14White
                            : AppTextStyles.font14Black)
                        .copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.purple,
                        ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
    );

    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
    }
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (!_formKeyStep1.currentState!.validate()) return;
    }
    if (_currentStep == 1) {
      if (_selectedCategories.isEmpty) {
        Toasts.displayToast(AppTexts.selectCat);
        return;
      }
    }
    if (_currentStep == 2) {
      if (!_formKeyStep3.currentState!.validate()) return;
    }

    if (_currentStep < 2) {
      setState(() => _currentStep++);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    }
  }

  void _finishSignup() {
    if (!_formKeyStep3.currentState!.validate()) return;

    context.read<AuthBloc>().add(
      SignupEvent(
        userName: username.text.trim(),
        email: email.text.trim(),
        pass: pass.text,
        confirmPass: confirmPass.text,
        type: (isTalker) ? UserType.talker.name : UserType.listener.name,
        favouriteCategories: _selectedCategories.toList(),
        image: _profileImage?.path,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final stepTitles = [
      AppTexts.welcomeSignup,
      AppTexts.selectPreferences,
      AppTexts.setUsernameProfileImage,
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackOrExit();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 48,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_rounded,
              color: isDark ? Colors.white : Colors.black87,
            ),
            onPressed: _handleBackOrExit,
          ),
        ),
        body: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            Form(
              key: _formKeyStep1,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppPadding.medium,
                  AppPadding.small,
                  AppPadding.medium,
                  AppPadding.medium,
                ),
                child: Column(
                  spacing: AppPadding.small,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    BuildHeader(
                      title: stepTitles[0],
                      waves: AppImages.wavesPurple,
                      compact: true,
                    ),
                    const SizedBox(height: AppPadding.small),
                    SectionTitle(text: AppTexts.enterCredentials),
                    CustomTextField(
                      controller: email,
                      hintText: AppTexts.enterYourEmail,
                      prefixIcon: const Icon(Icons.email_outlined),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppTexts.validatorEmailRequired;
                        }
                        if (!AppRegex.email.hasMatch(value)) {
                          return AppTexts.validatorEmailInvalid;
                        }
                        return null;
                      },
                      borderColor: AppColors.purple,
                    ),
                    const SizedBox(height: AppPadding.small),
                    CustomTextField(
                      controller: pass,
                      hintText: AppTexts.enterYourPass,
                      prefixIcon: const Icon(Icons.lock_outline),
                      obscureText: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppTexts.validatorPassRequired;
                        }
                        if (!AppRegex.password.hasMatch(value)) {
                          return AppTexts.validatorPassInvalid;
                        }
                        return null;
                      },

                      borderColor: AppColors.purple,
                      eyeColor: AppColors.purple,
                    ),

                    const SizedBox(height: AppPadding.small),
                    CustomTextField(
                      controller: confirmPass,
                      hintText: AppTexts.enterYourConfirmPass,
                      prefixIcon: const Icon(Icons.lock_outline),
                      obscureText: true,
                      validator: (value) {
                        if (value != pass.text) {
                          return AppTexts.passwordsDoNotMatch;
                        }
                        return null;
                      },

                      borderColor: AppColors.purple,
                      eyeColor: AppColors.purple,
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: MediaQuery.sizeOf(context).width * 0.9,
                      child: CustomElevatedButton(
                        text: AppTexts.next,
                        onPressed: _nextStep,
                        backgroundColor: AppColors.purple,
                        textSize: 18,
                      ),
                    ),
                    _loginInsteadFooter(),
                  ],
                ),
              ),
            ),

            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppPadding.medium,
                AppPadding.small,
                AppPadding.medium,
                AppPadding.medium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BuildHeader(
                    title: stepTitles[1],
                    waves: AppImages.wavesPurple,
                    compact: true,
                  ),
                  const SizedBox(height: AppPadding.small),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: Text(
                          UserType.listener.name,
                          style: (isTalker == false)
                              ? AppTextStyles.font16White
                              : (isDark
                                    ? AppTextStyles.font16White
                                    : AppTextStyles.font16Black),
                        ),
                        selected: !isTalker,
                        showCheckmark: false,
                        onSelected: (value) {
                          setState(() {
                            isTalker = false;
                          });
                        },
                        disabledColor: isDark
                            ? Colors.grey.shade900
                            : Colors.white,
                        selectedColor: AppColors.purple,
                        backgroundColor: isDark
                            ? Colors.grey.shade900
                            : Colors.white,
                      ),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        backgroundColor: isDark
                            ? Colors.grey.shade900
                            : Colors.white,
                        label: Text(
                          UserType.talker.name,
                          style: (isTalker == true)
                              ? AppTextStyles.font16White
                              : (isDark
                                    ? AppTextStyles.font16White
                                    : AppTextStyles.font16Black),
                        ),
                        selected: isTalker,
                        showCheckmark: false,
                        disabledColor: isDark
                            ? Colors.grey.shade900
                            : Colors.white,
                        selectedColor: AppColors.purple,
                        onSelected: (value) {
                          setState(() {
                            isTalker = true;
                          });
                        },
                      ),
                    ],
                  ),
                  ListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: ListeningCategory.values.map((cat) {
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: _selectedCategories.contains(cat.name)
                              ? AppColors.purple.withValues(alpha: 0.1)
                              : (isDark
                                    ? theme.colorScheme.surface
                                    : Colors.white),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _selectedCategories.contains(cat.name)
                                ? AppColors.purple
                                : (isDark
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade300),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.2 : 0.05,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: CheckboxListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          activeColor: AppColors.purple,
                          checkColor: Colors.white,
                          title: Text(
                            cat.displayName,
                            style:
                                (isDark
                                        ? AppTextStyles.font16White
                                        : AppTextStyles.font16Black)
                                    .copyWith(
                                      fontWeight: FontWeight.w600,
                                      color:
                                          _selectedCategories.contains(cat.name)
                                          ? AppColors.purple
                                          : (isDark
                                                ? Colors.white70
                                                : Colors.black87),
                                    ),
                          ),
                          subtitle: Text(
                            cat.description,
                            style:
                                (isDark
                                        ? AppTextStyles.font14White
                                        : AppTextStyles.font14Black)
                                    .copyWith(
                                      color: isDark
                                          ? Colors.white54
                                          : Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                          ),
                          value: _selectedCategories.contains(cat.name),
                          onChanged: (selected) {
                            setState(() {
                              if (selected == true) {
                                _selectedCategories.add(cat.name);
                              } else {
                                _selectedCategories.remove(cat.name);
                              }
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: MediaQuery.sizeOf(context).width * 0.9,
                    child: CustomElevatedButton(
                      text: AppTexts.next,
                      onPressed: _nextStep,
                      backgroundColor: AppColors.purple,
                      textSize: 18,
                    ),
                  ),
                  _loginInsteadFooter(),
                ],
              ),
            ),

            Form(
              key: _formKeyStep3,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppPadding.medium,
                  AppPadding.small,
                  AppPadding.medium,
                  AppPadding.medium,
                ),
                child: Column(
                  children: [
                    BuildHeader(
                      title: stepTitles[2],
                      waves: AppImages.wavesPurple,
                      compact: true,
                    ),
                    const SizedBox(height: AppPadding.small),
                    SectionTitle(text: AppTexts.finalizeProfile),
                    const SizedBox(height: AppPadding.small),

                    GestureDetector(
                      onTap: _pickImage,
                      child: CircleAvatar(
                        radius: 45,
                        backgroundColor: isDark
                            ? Colors.grey.shade900
                            : Colors.grey.shade100,
                        backgroundImage: _profileImage != null
                            ? FileImage(_profileImage!)
                            : null,
                        child: _profileImage == null
                            ? const Icon(
                                Icons.camera_alt,
                                size: 30,
                                color: AppColors.purple,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 30),

                    CustomTextField(
                      controller: username,
                      hintText: AppTexts.enterYourUserName,
                      prefixIcon: const Icon(Icons.person),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppTexts.validatorNameRequired;
                        }
                        if (value.length < 3 || value.length > 16) {
                          return AppTexts.validatorNameInvalid;
                        }
                        return null;
                      },
                      borderColor: AppColors.purple,
                    ),
                    const SizedBox(height: 20),
                    BlocConsumer<AuthBloc, AuthState>(
                      listener: (context, state) {
                        switch (state.requestState) {
                          case RequestState.loaded:
                            context.go(Routes.login);
                            break;
                          case RequestState.error:
                            Toasts.displayToast(
                              ErrorsHandle.getErrorMessage(
                                context,
                                state.error,
                              ),
                            );
                            break;
                          default:
                            break;
                        }
                      },
                      builder: (context, state) {
                        if (state.requestState == RequestState.loading) {
                          return SizedBox(
                            width: MediaQuery.sizeOf(context).width,
                            height: 125,
                            child: Lottie.asset(AppImages.loading),
                          );
                        }

                        return Column(
                          children: [
                            SizedBox(
                              width: MediaQuery.sizeOf(context).width * 0.9,
                              child: CustomElevatedButton(
                                text: AppTexts.finish,
                                onPressed: _finishSignup,
                                backgroundColor: AppColors.purple,
                                textSize: 18,
                              ),
                            ),
                            _loginInsteadFooter(),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
