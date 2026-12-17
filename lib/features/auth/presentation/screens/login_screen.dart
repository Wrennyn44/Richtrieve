import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/buttons/press_scale.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../state/auth_provider.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/forgot_password_otp_dialog.dart';
import '../widgets/social_login_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.adminOnly = false});

  final bool adminOnly;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = true;
  bool _obscurePassword = true;

  static const _ink = AppColors.deepNavy;
  static const _purple = AppColors.primary;
  static const _lavender = AppColors.primaryLight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkOAuthCallback();
    });
  }

  Future<void> _routeAfterAuth(AuthState authState) async {
    final user = authState.user;
    if (user == null) return;
    if (widget.adminOnly) {
      if (user.isActiveAdmin) {
        if (mounted) context.go('/admin/dashboard');
        return;
      }
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        _showError('Access denied: Admin privileges required');
      }
      return;
    }
    if (mounted) {
      context.go(user.isActiveAdmin ? '/admin/dashboard' : '/');
    }
  }

  Future<void> _checkOAuthCallback() async {
    final success = await ref
        .read(authProvider.notifier)
        .handleOAuthCallbackIfPresent();
    if (!mounted) return;
    if (success) {
      await _routeAfterAuth(ref.read(authProvider));
      return;
    }
    final error = ref.read(authProvider).error;
    if (error != null) {
      _showError(error);
    }
  }

  void _onPasswordReset() {
    final identifier = _identifierController.text.trim();
    final initialEmail = Validators.validateEmail(identifier) == null
        ? identifier
        : '';
    showForgotPasswordOtpDialog(context, initialEmail: initialEmail);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.lost),
      );
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    if (ref.read(authProvider).isLoading ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    await ref
        .read(authProvider.notifier)
        .login(_identifierController.text.trim(), _passwordController.text);
    if (!mounted) return;

    final result = ref.read(authProvider);
    if (result.isAuthenticated) {
      if (result.infoMessage != null && !widget.adminOnly) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(result.infoMessage!),
              backgroundColor: result.profileSyncPending
                  ? AppColors.lost
                  : AppColors.found,
            ),
          );
      }
      await _routeAfterAuth(result);
    } else if (result.error != null) {
      final err = result.error!;
      if (err.toLowerCase().contains('verify')) {
        final identifier = _identifierController.text.trim();
        final query = identifier.contains('@')
            ? '?email=${Uri.encodeComponent(identifier)}'
            : '';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(err),
              backgroundColor: AppColors.lost,
              action: SnackBarAction(
                label: 'Verify Email',
                textColor: Colors.white,
                onPressed: () => context.go('/verify-email$query'),
              ),
            ),
          );
      } else {
        _showError(err);
      }
    }
  }

  Future<void> _onGoogleSignIn() async {
    if (ref.read(authProvider).isLoading) return;
    await ref.read(authProvider.notifier).signInWithGoogle();
    if (!mounted) return;
    final authState = ref.read(authProvider);
    if (authState.isAuthenticated) {
      await _routeAfterAuth(authState);
      return;
    }
    final error = authState.error;
    if (error != null) {
      _showError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(),
                  _buildFormCard(authState.isLoading, authState.error),
                  const SizedBox(height: 20),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return SizedBox(
      height: 330,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/richwell_colleges_satellite.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          AppColors.background,
                          AppColors.background.withValues(alpha: 0.94),
                          AppColors.background.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 18, 8, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _brand(),
                const Spacer(),
                Text(
                  widget.adminOnly ? 'Admin Portal' : 'Welcome Back!',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.adminOnly
                      ? 'Sign in with an active administrator account.'
                      : 'Sign in to your account and be part of a safer campus.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 17,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: 78,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _purple,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _brand() {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.asset(
            'assets/richtrieve_logo.png',
            width: 58,
            height: 58,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        Container(width: 2, height: 56, color: AppColors.deepNavy),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BrandName(),
              SizedBox(height: 4),
              Text(
                'REPORT  •  FIND  •  RECONNECT',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard(bool isLoading, String? authError) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C25275B),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.adminOnly) ...[
              _buildTabs(),
              const SizedBox(height: 22),
            ],
            AuthTextField(
              controller: _identifierController,
              hint: 'Email or Username',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              validator: Validators.validateEmailOrUsername,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _passwordController,
              hint: 'Password',
              icon: Icons.lock_rounded,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _onLogin(),
              obscureText: _obscurePassword,
              validator: Validators.validatePassword,
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            if (authError != null) ...[
              const SizedBox(height: 8),
              _buildErrorMessage(authError),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 2,
              children: [
                Checkbox(
                  value: _rememberMe,
                  activeColor: _purple,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  onChanged: (value) =>
                      setState(() => _rememberMe = value ?? false),
                ),
                const Text(
                  'Remember Me',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w500),
                ),
                TextButton(
                  onPressed: isLoading ? null : _onPasswordReset,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 40),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Forgot Password?',
                    style: TextStyle(
                      color: _purple,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _primaryButton(
              text: 'Sign In',
              isLoading: isLoading,
              onPressed: _onLogin,
            ),
            if (!widget.adminOnly) ...[
              const SizedBox(height: 22),
              _divider(),
              const SizedBox(height: 16),
              SocialLoginButton(
                text: 'Continue with Google',
                iconWidget: const GoogleLogo(),
                onPressed: isLoading ? null : _onGoogleSignIn,
              ),
              const SizedBox(height: 18),
              PressScale(
                child: Material(
                  color: _lavender,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => context.push('/submit'),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.bolt_rounded, color: _purple, size: 34),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Report as Guest',
                                  style: TextStyle(
                                    color: _ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Submit a report without an account',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: _ink,
                            size: 26,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Back to Standard Sign In'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFECEBF5),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tab(
              label: 'Sign In',
              icon: Icons.person_rounded,
              selected: true,
              onTap: () {},
            ),
          ),
          Expanded(
            child: _tab(
              label: 'Create Account',
              icon: Icons.person_add_alt_1_rounded,
              selected: false,
              onTap: () => context.push('/register'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return PressScale(
      child: TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        style: TextButton.styleFrom(
          foregroundColor: selected ? Colors.white : AppColors.textSecondary,
          backgroundColor: selected ? _purple : Colors.transparent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String text,
    required VoidCallback onPressed,
    required bool isLoading,
  }) {
    return PrimaryButton(
      text: text,
      icon: Icons.arrow_forward_rounded,
      isLoading: isLoading,
      onPressed: onPressed,
      height: 60,
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lostBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.lost),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: const TextStyle(color: AppColors.lost)),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'or continue with',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        const Text(
          'R I C H t r i e v e',
          style: TextStyle(
            color: AppColors.deepNavy,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Ridgeview College  •  Campus Community',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Container(
          height: 4,
          width: 78,
          decoration: BoxDecoration(
            color: _purple,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ],
    );
  }
}

class _BrandName extends StatelessWidget {
  const _BrandName();

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'RICH',
            style: TextStyle(color: _LoginScreenState._ink),
          ),
          TextSpan(
            text: 'trieve',
            style: TextStyle(color: _LoginScreenState._purple),
          ),
        ],
      ),
      style: TextStyle(fontSize: 31, fontWeight: FontWeight.w800, height: 1),
    );
  }
}
