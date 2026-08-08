import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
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
import 'package:liste/screens/auth/presentation/auth_flow_ui/widgets/auth_role_selector.dart';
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
  bool isTalker = false;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  String get _selectedType =>
      isTalker ? UserType.talker.name : UserType.listener.name;

  void _submitEmailLogin(BuildContext context) {
    if (!_key.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      LoginEvent(
        email: email.text.trim(),
        pass: pass.text.trim(),
        selectedType: _selectedType,
      ),
    );
  }

  void _submitGoogleLogin(BuildContext context) {
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(LoginWithGoogleEvent(type: _selectedType));
  }

  void _navigateAfterLogin(BuildContext context, AuthState state) {
    final type = state.userModel.type;
    final cats = state.userModel.listeningCategories;

    switch (type) {
      case 'listener':
        context.go(Routes.listenerHome, extra: cats);
      case 'talker':
        context.go(Routes.talkerHome, extra: cats);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider(
      create: (_) => sl<AuthBloc>(),
      child: AuthShell(
        title: AppTexts.welcomeMessage,
        subtitle: AppTexts.enterCredentials,
        footer: AuthLinkRow(
          prompt: AppTexts.noAccount,
          actionLabel: AppTexts.signup,
          onTap: () => context.push(Routes.signup),
        ),
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            switch (state.requestState) {
              case RequestState.loaded:
                _navigateAfterLogin(context, state);
              case RequestState.error:
                final message = ErrorsHandle.getErrorMessage(
                  context,
                  state.error,
                );
                if (message.isEmpty) break;
                Toasts.displayToast(message);
              default:
                break;
            }
          },
          builder: (context, state) {
            if (state.requestState == RequestState.loading) {
              return SizedBox(
                height: 180,
                child: Center(child: Lottie.asset(AppImages.loading)),
              );
            }

            return Form(
              key: _key,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppTexts.selectRole,
                    style:
                        (isDark
                                ? AppTextStyles.font14White
                                : AppTextStyles.font14Black)
                            .copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                  ),
                  const SizedBox(height: 10),
                  AuthRoleSelector(
                    isTalker: isTalker,
                    onChanged: (talker) => setState(() => isTalker = talker),
                  ),
                  const SizedBox(height: AppPadding.large),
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
                    onSubmitted: (_) => _submitEmailLogin(context),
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
                  AuthGradientButton(
                    label: AppTexts.login,
                    onPressed: () => _submitEmailLogin(context),
                  ),
                  const SizedBox(height: AppPadding.large),
                  AuthOrDivider(label: AppTexts.orContinueWith),
                  const SizedBox(height: AppPadding.large),
                  AuthGoogleButton(
                    label: AppTexts.loginWithGoogle,
                    onPressed: () => _submitGoogleLogin(context),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
