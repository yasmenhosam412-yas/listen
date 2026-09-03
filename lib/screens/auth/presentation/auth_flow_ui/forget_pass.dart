import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_regex.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_form_widgets.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_shell.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/auth/presentation/controller/auth_state.dart';

class ForgetPass extends StatefulWidget {
  const ForgetPass({super.key});

  @override
  State<ForgetPass> createState() => _ForgetPassState();
}

class _ForgetPassState extends State<ForgetPass> {
  final TextEditingController email = TextEditingController();
  final GlobalKey<FormState> _key = GlobalKey<FormState>();

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<AuthBloc>(),
      child: AuthShell(
        title: AppTexts.forgetTitle,
        subtitle: AppTexts.forgetPassFriendly,
        accent: AppColors.amber,
        accentSecondary: AppColors.amberTwo,
        heroIcon: Icons.lock_reset_rounded,
        onBack: () => context.pop(),
        footer: AuthLinkRow(
          prompt: AppTexts.haveAccountAlready,
          actionLabel: AppTexts.login,
          accent: AppColors.amberTwo,
          onTap: () => context.go(Routes.login),
        ),
        child: Form(
          key: _key,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthFormCard(
                accent: AppColors.amber,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthInfoBanner(
                      message: AppTexts.checkYourSpam,
                      icon: Icons.mark_email_unread_outlined,
                      accent: AppColors.amber,
                    ),
                    const SizedBox(height: AppPadding.large),
                    AuthSectionHeader(
                      label: AppTexts.enterYourEmail,
                      icon: Icons.email_outlined,
                      accent: AppColors.amber,
                    ),
                    CustomTextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      hintText: AppTexts.enterYourEmail,
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        color: AppColors.amber.withValues(alpha: 0.9),
                      ),
                      borderColor: AppColors.amber,
                      eyeColor: AppColors.amber,
                      textInputAction: TextInputAction.done,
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
                    const SizedBox(height: AppPadding.xlarge),
                    BlocConsumer<AuthBloc, AuthState>(
                      listener: (context, state) {
                        switch (state.requestState) {
                          case RequestState.loaded:
                            context.go(Routes.login);
                            Toasts.displayToast(AppTexts.checkYourSpam);
                          case RequestState.error:
                            Toasts.displayToast(
                              ErrorsHandle.getErrorMessage(
                                context,
                                state.error,
                              ),
                            );
                          default:
                            break;
                        }
                      },
                      builder: (context, state) {
                        final isLoading =
                            state.requestState == RequestState.loading;

                        return AuthGradientButton(
                          label: AppTexts.resetPass,
                          accent: AppColors.amber,
                          accentSecondary: AppColors.amberTwo,
                          icon: Icons.send_rounded,
                          isLoading: isLoading,
                          onPressed: isLoading
                              ? null
                              : () {
                                  if (_key.currentState!.validate()) {
                                    context.read<AuthBloc>().add(
                                      ForgetPassEvent(
                                        email: email.text.trim(),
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
            ],
          ),
        ),
      ),
    );
  }
}
