import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../services/admin_access.dart';

class AdminAccessGate extends ConsumerWidget {
  const AdminAccessGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(adminAccessProvider);
    return access.when(
      loading: () => const Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: LinearProgressIndicator(minHeight: 3),
          ),
        ),
      ),
      error: (_, _) => _AccessDenied(
        message: 'Administrator access could not be verified.',
        actionLabel: 'Retry',
        onPressed: () => ref.invalidate(adminAccessProvider),
      ),
      data: (value) => switch (value) {
        AdminAccess.allowed => child,
        AdminAccess.signedOut => _RedirectToLogin(
          onRedirect: () => context.go('/admin/login'),
        ),
        AdminAccess.denied => _AccessDenied(
          message: 'This account does not have administrator access.',
          actionLabel: 'Return to Richtrieve',
          onPressed: () => context.go('/'),
        ),
      },
    );
  }
}

class _RedirectToLogin extends StatefulWidget {
  const _RedirectToLogin({required this.onRedirect});

  final VoidCallback onRedirect;

  @override
  State<_RedirectToLogin> createState() => _RedirectToLoginState();
}

class _RedirectToLoginState extends State<_RedirectToLogin> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRedirect();
    });
  }

  @override
  Widget build(BuildContext context) {
    return _AccessDenied(
      message: 'Sign in with an administrator account to continue.',
      actionLabel: 'Sign in',
      onPressed: widget.onRedirect,
    );
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied({
    required this.message,
    required this.actionLabel,
    required this.onPressed,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.admin_panel_settings_outlined,
                  size: 52,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 18),
                Text(
                  'Admin access required',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(onPressed: onPressed, child: Text(actionLabel)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
