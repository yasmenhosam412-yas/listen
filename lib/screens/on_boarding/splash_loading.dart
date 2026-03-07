import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:lottie/lottie.dart';

import '../auth/presentation/controller/auth_state.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(UserAutoLoginEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.userType == UserType.listener.name) {
            final stateRouter = GoRouterState.of(context);
            // Don't navigate if we are already redirected by a deep link
            // In go_router 7.1.1, use 'location' instead of 'uri'
            if (!stateRouter.location.contains(Routes.listenerHome)) {
              context.go(Routes.listenerHome, extra: state.categories);
            }
          }
          if (state.userType == UserType.talker.name) {
            context.go(Routes.talkerHome, extra: state.categories);
          }
        },
        child: Center(child: Lottie.asset(AppImages.pleaseWait)),
      ),
    );
  }
}
