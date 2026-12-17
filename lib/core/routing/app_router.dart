import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app_shell.dart';
import '../../features/admin/screens/admin_claims_screen.dart'
    deferred as admin_claims_screen;
import '../../features/admin/screens/admin_dashboard_screen.dart'
    deferred as admin_dashboard_screen;
import '../../features/admin/screens/admin_items_screen.dart'
    deferred as admin_items_screen;
import '../../features/admin/screens/admin_lost_report_verification_screen.dart'
    deferred as admin_lost_verification_screen;
import '../../features/admin/screens/admin_map_verification_screen.dart'
    deferred as admin_map_verification_screen;
import '../../features/admin/screens/admin_profile_screen.dart'
    deferred as admin_profile_screen;
import '../../features/admin/screens/admin_reports_screen.dart'
    deferred as admin_reports_screen;
import '../../features/admin/screens/admin_users_screen.dart'
    deferred as admin_users_screen;
import '../../features/admin/screens/admin_verification_screen.dart'
    deferred as admin_verification_screen;
import '../../features/admin/widgets/admin_access_gate.dart';
import '../../features/admin/widgets/admin_shell.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/verify_email_screen.dart';
import '../../features/auth/presentation/screens/verify_recovery_otp_screen.dart';
import '../../features/auth/presentation/state/auth_provider.dart';
import '../../features/feed/presentation/screens/item_detail_screen.dart';
import '../../features/feed/presentation/screens/my_reports_screen.dart';
import '../../features/feed/presentation/screens/pending_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart'
    deferred as map_screen;
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/submission/presentation/screens/submit_screen.dart';

class _DeferredRouteWidget extends StatefulWidget {
  const _DeferredRouteWidget({
    required this.loadLibrary,
    required this.builder,
  });

  final Future<void> Function() loadLibrary;
  final WidgetBuilder builder;

  @override
  State<_DeferredRouteWidget> createState() => _DeferredRouteWidgetState();
}

class _DeferredRouteWidgetState extends State<_DeferredRouteWidget> {
  late final Future<void> _loadFuture = widget.loadLibrary();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Text(
                  'Failed to load page. Please refresh.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            );
          }
          return widget.builder(context);
        }
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: const SizedBox.expand(),
        );
      },
    );
  }
}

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
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.uri.path;

      final inRecoveryFlow =
          auth.recoveryEmail != null ||
          auth.recoveryVerified ||
          auth.recoverySessionValid;
      if (inRecoveryFlow) {
        if (auth.recoveryVerified && auth.recoverySessionValid) {
          if (location != '/reset-password') {
            return '/reset-password';
          }
          return null;
        }
        if (location == '/forgot-password' ||
            location == '/forgot-password/verify-otp' ||
            location == '/reset-password') {
          return null;
        }
        return '/forgot-password/verify-otp';
      }

      if (auth.pendingVerificationEmail != null &&
          location != '/verify-email') {
        final email = Uri.encodeComponent(auth.pendingVerificationEmail!);
        return '/verify-email?email=$email';
      }

      return null;
    },
    routes: [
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
                builder: (context, state) => _DeferredRouteWidget(
                  loadLibrary: map_screen.loadLibrary,
                  builder: (_) => map_screen.MapScreen(),
                ),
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
                path: '/settings',
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/profile',
        name: 'profile',
        redirect: (_, _) => '/settings',
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/admin/login',
        name: 'admin-login',
        pageBuilder: (context, state) => _fadeTransition(
          context: context,
          state: state,
          child: const LoginScreen(adminOnly: true),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/admin',
        redirect: (_, _) => '/admin/dashboard',
      ),
      ShellRoute(
        builder: (context, state, child) => AdminAccessGate(
          child: AdminShell(location: state.uri.path, child: child),
        ),
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            name: 'admin-dashboard',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_dashboard_screen.loadLibrary,
              builder: (_) => admin_dashboard_screen.AdminDashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/users',
            name: 'admin-users',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_users_screen.loadLibrary,
              builder: (_) => admin_users_screen.AdminUsersScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/items',
            name: 'admin-items',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_items_screen.loadLibrary,
              builder: (_) => admin_items_screen.AdminItemsScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/lost-verification',
            name: 'admin-lost-verification',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_lost_verification_screen.loadLibrary,
              builder: (_) =>
                  admin_lost_verification_screen.AdminLostReportVerificationScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/verification',
            name: 'admin-verification',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_verification_screen.loadLibrary,
              builder: (_) =>
                  admin_verification_screen.AdminVerificationScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/map-verification',
            name: 'admin-map-verification',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_map_verification_screen.loadLibrary,
              builder: (_) =>
                  admin_map_verification_screen.AdminMapVerificationScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/claims',
            name: 'admin-claims',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_claims_screen.loadLibrary,
              builder: (_) => admin_claims_screen.AdminClaimsScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/reports',
            name: 'admin-reports',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_reports_screen.loadLibrary,
              builder: (_) => admin_reports_screen.AdminReportsScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/profile',
            name: 'admin-profile',
            builder: (_, _) => _DeferredRouteWidget(
              loadLibrary: admin_profile_screen.loadLibrary,
              builder: (_) => admin_profile_screen.AdminProfileScreen(),
            ),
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
        path: '/my-reports',
        name: 'my-reports',
        pageBuilder: (context, state) => _slideTransition(
          context: context,
          state: state,
          child: const MyReportsScreen(),
        ),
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
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/forgot-password',
        name: 'forgot-password',
        pageBuilder: (context, state) => _slideTransition(
          context: context,
          state: state,
          child: ForgotPasswordScreen(
            initialEmail: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/forgot-password/verify-otp',
        name: 'verify-recovery-otp',
        pageBuilder: (context, state) => _slideTransition(
          context: context,
          state: state,
          child: VerifyRecoveryOtpScreen(
            initialEmail: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/reset-password',
        name: 'reset-password',
        builder: (_, _) => const ResetPasswordScreen(),
      ),
    ],
  );
  ref.listen(authProvider, (_, _) => router.refresh());
  return router;
});
