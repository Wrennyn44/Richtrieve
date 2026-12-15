import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../state/auth_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;
  bool _redirecting = false;

  static const _pages = [
    _OnboardingPage(
      accent: AppColors.primary,
      icon: Icons.shield_outlined,
      title: 'Safe & Private',
      subtitle: 'Your identity stays private while you arrange a verified handover. Locations are shared as campus landmarks.',
      tag: 'Privacy first',
    ),
    _OnboardingPage(
      accent: AppColors.found,
      icon: Icons.location_on_outlined,
      title: 'Made for your campus',
      subtitle: 'Find and return belongings across Richwell Colleges, Inc. in Plaridel, Bulacan.',
      tag: 'Your campus',
    ),
    _OnboardingPage(
      accent: AppColors.primary,
      icon: Icons.add_a_photo_outlined,
      title: 'Report in a few steps',
      subtitle: 'Add a photo, describe the item, and share a safe public location with your campus community.',
      tag: 'Quick to use',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage == _pages.length - 1) {
      context.go('/login');
      return;
    }

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(_currentPage + 1);
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authProvider).isAuthenticated;
    if (isAuthenticated && !_redirecting) {
      _redirecting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/');
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemCount: _pages.length,
                itemBuilder: (context, index) =>
                    _OnboardingPageView(page: _pages[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.pagePadding,
                8,
                AppDimensions.pagePadding,
                20,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (index) {
                      final selected = _currentPage == index;
                      return AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: selected ? 20 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (_currentPage > 0) ...[
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Skip'),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: PrimaryButton(
                          text: _currentPage == _pages.length - 1
                              ? 'Get Started'
                              : 'Continue',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: _nextPage,
                        ),
                      ),
                    ],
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

class _OnboardingPage {
  const _OnboardingPage({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tag,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;
  final String tag;
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.pagePadding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - AppDimensions.pagePadding * 2,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/richtrieve_logo.png',
                  width: 84,
                  height: 84,
                  semanticLabel: 'RICHtrieve logo',
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: page.accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    page.tag,
                    style: TextStyle(
                      color: page.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: page.accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Icon(page.icon, size: 48, color: page.accent),
                ),
                const SizedBox(height: 28),
                Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.deepNavy,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Text(
                    page.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
