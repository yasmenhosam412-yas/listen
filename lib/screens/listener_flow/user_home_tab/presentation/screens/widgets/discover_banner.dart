import 'package:flutter/material.dart';

import '../../../../../../core/utils/app_colors.dart';
import '../../../../../../core/utils/app_texts.dart';

class DiscoverBanner extends StatelessWidget {
  const DiscoverBanner({super.key, required this.onSurprise});

  final VoidCallback onSurprise;

  @override
  Widget build(BuildContext context) {
    final textDir = Directionality.of(context);
    final isRtl = textDir == TextDirection.rtl;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.22,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: const [
            AppColors.primary,
            AppColors.primary2,
            Color(0xFF6A11CB),
          ],
          begin: AlignmentDirectional.topStart.resolve(textDir),
          end: AlignmentDirectional.bottomEnd.resolve(textDir),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: Transform.translate(
                offset: Offset(isRtl ? -20 : 20, -20),
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 100, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 16),
                  Text(
                    AppTexts.mystery_discovery,
                    textAlign: TextAlign.start,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    AppTexts.discovery_desc,
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 20),
                child: GestureDetector(
                  onTap: onSurprise,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
