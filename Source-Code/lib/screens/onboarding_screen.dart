import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.accent,
    required this.badge,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color accent;
  final String badge;
  final String title;
  final String description;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _slides = [
    _OnboardingSlide(
      icon: Icons.domain_add_rounded,
      accent: AppColors.modernBlue,
      badge: 'BUILDING MANAGEMENT',
      title: 'Organize Building Layouts',
      description:
          'Add multi-floor buildings, define zones and occupancy details, and keep every facility profile ready for inspection.',
    ),
    _OnboardingSlide(
      icon: Icons.door_sliding_outlined,
      accent: AppColors.emergencyRed,
      badge: 'EMERGENCY EXIT PLANNING',
      title: 'Mark Exits & Safety Gear',
      description:
          'Pinpoint primary and secondary exits, staircases, fire extinguishers, and assembly points so nothing is left unclear.',
    ),
    _OnboardingSlide(
      icon: Icons.alt_route_rounded,
      accent: AppColors.modernBlue,
      badge: 'EVACUATION ROUTE CREATION',
      title: 'Map Smart Exit Routes',
      description:
          'Design clear, unobstructed evacuation pathways across every floor and generate emergency plans occupants can trust.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.slateText,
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
                  TextButton(
                    onPressed: widget.onComplete,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 144,
                          height: 144,
                          decoration: BoxDecoration(
                            color: slide.accent.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: slide.accent.withValues(alpha: 0.22),
                              width: 2,
                            ),
                          ),
                          child: Icon(slide.icon, size: 68, color: slide.accent),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.lightGrey,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: AppColors.borderGrey),
                          ),
                          child: Text(
                            slide.badge,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: slide.accent,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.slateText,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.description,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: AppColors.mutedText,
                                height: 1.5,
                              ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: active ? 26 : 8,
                        decoration: BoxDecoration(
                          color: active ? AppColors.modernBlue : AppColors.borderGrey,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      backgroundColor: isLast ? AppColors.emergencyRed : AppColors.modernBlue,
                    ),
                    child: Text(isLast ? 'Get Started' : 'Continue'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
