import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/errors/errors_handle.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/utils/app_regex.dart';
import '../../../../core/utils/toasts.dart';
import '../../../../core/widgets/build_header.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  TextEditingController email = TextEditingController();

  TextEditingController pass = TextEditingController();

  final GlobalKey<FormState> _key = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (BuildContext context) {
        return AuthBloc(sl(), sl(), sl(), sl(), sl());
      },
      child: Scaffold(
        body: SingleChildScrollView(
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
                    title: AppTexts.welcomeMessage,
                    waves: AppImages.waves,
                  ),
                  SizedBox(height: AppPadding.medium),
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppPadding.medium,
                      vertical: AppPadding.small,
                    ),
                    padding: const EdgeInsets.all(AppPadding.medium),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        AppTexts.enterCredentials,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.font16Black.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: AppPadding.small),
                  CustomTextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    hintText: AppTexts.enterYourEmail,
                    prefixIcon: Icon(Icons.email_outlined),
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
                  SizedBox(height: AppPadding.small),
                  CustomTextField(
                    controller: pass,
                    keyboardType: TextInputType.text,
                    hintText: AppTexts.enterYourPass,
                    prefixIcon: Icon(Icons.lock_outline),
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
                  ),
                  SizedBox(height: 4),
                  GestureDetector(
                    onTap: () {
                      context.push(Routes.forgetPass);
                    },
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        AppTexts.forgetPass,
                        style: AppTextStyles.font14Black,
                      ),
                    ),
                  ),
                  SizedBox(height: AppPadding.xlarge),
                  BlocConsumer<AuthBloc, AuthState>(
                    listener: (context, state) {
                      switch (state.requestState) {
                        case RequestState.loaded:
                          _onUserTypeNavigate(
                            state.userModel.id,
                            state.userModel.type,
                            state.userModel.listeningCategories,
                            context,
                          );
                          break;
                        case RequestState.error:
                          Toasts.displayToast(
                            ErrorsHandle.getErrorMessage(context, state.error),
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
                          text: AppTexts.login,
                          onPressed: () {
                            if (_key.currentState!.validate()) {
                              context.read<AuthBloc>().add(
                                LoginEvent(
                                  email: email.text.trim(),
                                  pass: pass.text.trim(),
                                ),
                              );
                            }
                          },
                          backgroundColor: AppColors.primary,
                          textSize: 18,
                        ),
                      );
                    },
                  ),
                  SizedBox(height: AppPadding.medium),
                  GestureDetector(
                    onTap: () {
                      context.push(Routes.signup);
                    },
                    child: Text.rich(
                      style: AppTextStyles.font14Black,
                      TextSpan(
                        children: [
                          TextSpan(text: AppTexts.noAccount),
                          TextSpan(
                            text: " ${AppTexts.signup} ",
                            style: AppTextStyles.font14Black.copyWith(
                              fontWeight: FontWeight.w600,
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
        ),
      ),
    );
  }

  void _onUserTypeNavigate(
    String uid,
    String type,
    List<String> cats,
    BuildContext context,
  ) {
    if (kDebugMode) {
      print(cats);
    }
    switch (type) {
      case "listener":
        {
          if (kDebugMode) {
            print(cats);
          }
          context.go(Routes.listenerHome, extra: cats);
          context.read<AuthBloc>().add(
            SaveUserForAutoLoginEvent(uid, type, cats),
          );
        }
      case "talker" :{
        context.go(Routes.talkerHome, extra: cats);
        context.read<AuthBloc>().add(
          SaveUserForAutoLoginEvent(uid, type, cats),
        );

      }
    }
  }
}
