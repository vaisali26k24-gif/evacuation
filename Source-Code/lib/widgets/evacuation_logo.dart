import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class EvacuationLogo extends StatelessWidget {
  const EvacuationLogo({
    super.key,
    this.size = 72,
    this.showText = true,
    this.lightText = false,
  });

  final double size;
  final bool showText;
  final bool lightText;

  @override
  Widget build(BuildContext context) {
    final titleColor = lightText ? AppColors.pureWhite : AppColors.slateText;
    final subtitleColor = lightText ? Colors.white70 : AppColors.mutedText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.modernBlue, AppColors.deepBlue],
            ),
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(
                color: AppColors.modernBlue.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.apartment_rounded,
                color: AppColors.pureWhite,
                size: size * 0.54,
              ),
              Positioned(
                right: size * 0.14,
                bottom: size * 0.14,
                child: Container(
                  padding: EdgeInsets.all(size * 0.06),
                  decoration: const BoxDecoration(
                    color: AppColors.emergencyRed,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.exit_to_app_rounded,
                    color: AppColors.pureWhite,
                    size: size * 0.24,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 14),
          RichText(
            text: TextSpan(
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: titleColor,
                  ),
              children: const [
                TextSpan(text: 'Evacuation'),
                TextSpan(
                  text: 'Flow',
                  style: TextStyle(color: AppColors.emergencyRed),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Plan Safe. Evacuate Smart.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: subtitleColor,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
          ),
        ],
      ],
    );
  }
}
