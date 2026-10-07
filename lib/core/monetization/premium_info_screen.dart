import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';

class PremiumInfoScreen extends StatelessWidget {
  const PremiumInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppTexts.premiumTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AppTexts.allFeaturesFree,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  }
}
