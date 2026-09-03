import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/widgets/home_upgrade_alert.dart';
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
    unawaited(AppUpgrader.ensureInitialized());
    _checkAuth();
  }

  void _checkAuth() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.read<AuthBloc>().add(FetchUserTypeEvent(user.uid));
    } else {
      context.read<AuthBloc>().add(UserAutoLoginEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.requestState == RequestState.loaded) {
            if (state.userType == UserType.listener.name) {
              final cats = state.categories.isNotEmpty
                  ? state.categories
                  : state.userModel.listeningCategories;
              context.go(Routes.listenerHome, extra: cats);
            } else if (isCreatorUserType(state.userType)) {
              final cats = state.categories.isNotEmpty
                  ? state.categories
                  : state.userModel.listeningCategories;
              final writer = state.userType == UserType.writer.name;
              context.go(
                writer ? '${Routes.talkerHome}?mode=writer' : Routes.talkerHome,
                extra: cats,
              );
            } else {
              context.go(Routes.login);
            }
          } else if (state.requestState == RequestState.error) {
            context.go(Routes.login);
          }
        },
        child: Center(child: Lottie.asset(AppImages.pleaseWait)),
      ),
    );
  }
}
