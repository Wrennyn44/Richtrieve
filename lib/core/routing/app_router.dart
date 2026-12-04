import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app_shell.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/verify_email_screen.dart';
import '../../features/feed/presentation/screens/item_detail_screen.dart';
import '../../features/feed/presentation/screens/pending_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/submission/presentation/screens/submit_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Slide-in page transition (right → left for push, left → right for pop)
CustomTransitionPage<T> _slideTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  final duration = reduceMotion
      ? Duration.zero
      : const Duration(milliseconds: 220);
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      const begin = Offset(0.035, 0.0);
      const end = Offset.zero;
      const curve = Curves.easeOutCubic;
      final tween = Tween(
        begin: begin,
        end: end,
      ).chain(CurveTween(curve: curve));
      final offsetAnimation = animation.drive(tween);
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: curve)),
        child: SlideTransition(position: offsetAnimation, child: child),
      );
    },
  );
}

/// Fade transition for modal / overlay routes
CustomTransitionPage<T> _fadeTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  final duration = reduceMotion
      ? Duration.zero
      : const Duration(milliseconds: 180);
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeOutCubic).animate(animation),
        child: child,
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/onboarding',
    routes: [
      // ── Onboarding (pre-auth)
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/onboarding',
        name: 'onboarding',
        pageBuilder: (context, state) => _fadeTransition(
          context: context,
          state: state,
          child: const OnboardingScreen(),
        ),
      ),

      // ── Main Shell (bottom nav)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                name: 'map',
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pending',
                name: 'pending',
                builder: (context, state) => const PendingScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: 'profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Standalone routes with slide transition
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/items/:id',
        name: 'item-detail',
        pageBuilder: (context, state) {
          final itemId = state.pathParameters['id'] ?? '';
          return _slideTransition(
            context: context,
            state: state,
            child: ItemDetailScreen(itemId: itemId),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/submit',
        name: 'submit',
        pageBuilder: (context, state) => _slideTransition(
          context: context,
          state: state,
          child: const SubmitScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/login',
        name: 'login',
        pageBuilder: (context, state) => _fadeTransition(
          context: context,
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/register',
        name: 'register',
        pageBuilder: (context, state) => _slideTransition(
          context: context,
          state: state,
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/verify-email',
        name: 'verify-email',
        pageBuilder: (context, state) => _slideTransition(
          context: context,
          state: state,
          child: VerifyEmailScreen(
            initialEmail: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ),
    ],
  );
});
