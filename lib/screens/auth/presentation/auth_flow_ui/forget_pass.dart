import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/errors/errors_handle.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_images.dart';
import '../../../../core/utils/app_regex.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../../../core/utils/app_texts.dart';
import '../../../../core/utils/bloc_enum.dart';
import '../../../../core/utils/paddings.dart';
import '../../../../core/utils/toasts.dart';
import '../../../../core/widgets/build_header.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../controller/auth_event.dart';
import '../controller/auth_state.dart';

class ForgetPass extends StatefulWidget {
  const ForgetPass({super.key});

  @override
  State<ForgetPass> createState() => _ForgetPassState();
}

class _ForgetPassState extends State<ForgetPass> {
  TextEditingController email = TextEditingController();

  final GlobalKey<FormState> _key = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocProvider(
      create: (context) => AuthBloc(sl(), sl(), sl(), sl(), sl(), sl()),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: SingleChildScrollView(
            child: Form(
              key: _key,
              child: Padding(
                padding: const EdgeInsets.all(AppPadding.medium),
                child: Column(
                  spacing: AppPadding.small,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    BuildHeader(
                      title: AppTexts.forgetPassFriendly,
                      waves: AppImages.wavesAmber,
                    ),
                    SizedBox(height: AppPadding.medium),
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppPadding.medium,
                        vertical: AppPadding.small,
                      ),
                      padding: const EdgeInsets.all(AppPadding.medium),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.amber.withValues(alpha: 0.2) : AppColors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          AppTexts.forgetTitle,
                          textAlign: TextAlign.center,
                          style: (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black).copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.amber,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: AppPadding.small),
                    CustomTextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      hintText: AppTexts.enterYourEmail,
                      prefixIcon: const Icon(Icons.email_outlined),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return AppTexts.validatorEmailRequired;
                        }
                        if (!AppRegex.email.hasMatch(value)) {
                          return AppTexts.validatorEmailInvalid;
                        }
                        return null;
                      },
                      borderColor: AppColors.amber,
                    ),
                    SizedBox(height: AppPadding.xlarge),
                    BlocConsumer<AuthBloc, AuthState>(
                      listener: (context, state) {
                        switch (state.requestState) {
                          case RequestState.loaded:
                            context.go(Routes.login);
                            Toasts.displayToast(AppTexts.checkYourSpam);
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

                        return SizedBox(
                          width: MediaQuery.sizeOf(context).width * 0.9,
                          child: CustomElevatedButton(
                            text: AppTexts.resetPass,
                            onPressed: () {
                              if (_key.currentState!.validate()) {
                                context.read<AuthBloc>().add(
                                  ForgetPassEvent(email: email.text.trim()),
                                );
                              }
                            },
                            backgroundColor: AppColors.amber,
                            textSize: 18,
                          ),
                        );
                      },
                    ),
                    SizedBox(height: AppPadding.medium),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
