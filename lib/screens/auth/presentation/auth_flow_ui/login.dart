import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_regex.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_shell.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';
import 'package:lottie/lottie.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final TextEditingController email = TextEditingController();
  final TextEditingController pass = TextEditingController();
  final GlobalKey<FormState> _key = GlobalKey<FormState>();

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (BuildContext context) {
        return AuthBloc(sl(), sl(), sl(), sl(), sl(), sl());
      },
      child: AuthShell(
        title: AppTexts.welcomeMessage,
        subtitle: AppTexts.enterCredentials,
        footer: AuthLinkRow(
          prompt: AppTexts.noAccount,
          actionLabel: AppTexts.signup,
          onTap: () => context.push(Routes.signup),
        ),
        child: Form(
          key: _key,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                hintText: AppTexts.enterYourEmail,
                prefixIcon: const Icon(Icons.email_outlined),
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
                keyboardType: TextInputType.text,
                hintText: AppTexts.enterYourPass,
                prefixIcon: const Icon(Icons.lock_outline),
                obscureText: true,
                textInputAction: TextInputAction.done,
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
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => context.push(Routes.forgetPass),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                  ),
                  child: Text(AppTexts.forgetPass),
                ),
              ),
              const SizedBox(height: AppPadding.small),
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
                    label: AppTexts.login,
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
                  );
                },
              ),
            ],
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
      case 'listener':
        context.go(Routes.listenerHome, extra: cats);
        context.read<AuthBloc>().add(
          SaveUserForAutoLoginEvent(uid, type, cats),
        );
      case 'talker':
        context.go(Routes.talkerHome, extra: cats);
        context.read<AuthBloc>().add(
          SaveUserForAutoLoginEvent(uid, type, cats),
        );
    }
  }
}
