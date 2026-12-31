import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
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

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final TextEditingController email = TextEditingController();
  final TextEditingController pass = TextEditingController();
  final GlobalKey<FormState> _key = GlobalKey<FormState>();
  UserType selectedRole = UserType.listener;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  String get _selectedType => selectedRole.name;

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

  void _submitAppleLogin(BuildContext context) {
    FocusScope.of(context).unfocus();
    final appleSupported =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (!appleSupported) {
      Toasts.displayToast(AppTexts.appleSignInUnavailable);
      return;
    }
    context.read<AuthBloc>().add(LoginWithAppleEvent(type: _selectedType));
  }

  void _navigateAfterLogin(BuildContext context, AuthState state) {
    context.read<CoachCubit>().hydrate(state.userModel.coachId);
    context.read<CoachCubit>().syncFromRemote();
    final type = state.userModel.type;
    final cats = state.userModel.listeningCategories;

    if (type == 'listener') {
      context.go(Routes.listenerHome, extra: cats);
      return;
    }
    if (isCreatorUserType(type)) {
      context.go(Routes.talkerHome, extra: cats);
      return;
    }
    context.go(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AuthBloc>(),
      child: AuthShell(
        title: AppTexts.welcomeMessage,
        subtitle: AppTexts.enterCredentials,
        heroIcon: Icons.waving_hand_rounded,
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
            final isLoading = state.requestState == RequestState.loading;

            return Form(
              key: _key,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                          onChanged: (role) =>
                              setState(() => selectedRole = role),
                        ),
                        const SizedBox(height: AppPadding.large),
                        AuthSectionHeader(
                          label: AppTexts.login,
                          icon: Icons.lock_outline_rounded,
                        ),
                        CustomTextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          hintText: AppTexts.enterYourEmail,
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: AppColors.primary.withValues(alpha: 0.8),
                          ),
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
                          prefixIcon: Icon(
                            Icons.lock_outline,
                            color: AppColors.primary.withValues(alpha: 0.8),
                          ),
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
                        AuthTextLink(
                          label: AppTexts.forgetPass,
                          onTap: () => context.push(Routes.forgetPass),
                        ),
                        const SizedBox(height: AppPadding.small),
                        AuthGradientButton(
                          label: AppTexts.login,
                          icon: Icons.arrow_forward_rounded,
                          isLoading: isLoading,
                          onPressed: isLoading
                              ? null
                              : () => _submitEmailLogin(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppPadding.large),
                  AuthOrDivider(label: AppTexts.orContinueWith),
                  const SizedBox(height: AppPadding.large),
                  AuthAppleButton(
                    label: AppTexts.loginWithApple,
                    isLoading: isLoading,
                    onPressed: isLoading
                        ? null
                        : () => _submitAppleLogin(context),
                  ),
                  const SizedBox(height: AppPadding.medium),
                  AuthGoogleButton(
                    label: AppTexts.loginWithGoogle,
                    onPressed: isLoading
                        ? null
                        : () => _submitGoogleLogin(context),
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
