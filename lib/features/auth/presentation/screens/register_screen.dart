import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/buttons/press_scale.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../state/auth_provider.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/social_login_button.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _passwordMeetsMinimum = false;

  static const _ink = AppColors.deepNavy;
  static const _purple = AppColors.primary;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    if (ref.read(authProvider).isLoading ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final fullName =
        '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'
            .trim();
    await ref
        .read(authProvider.notifier)
        .register(
          name: fullName,
          email: _emailController.text.trim(),
          password: _passwordController.text,
          username: _usernameController.text.trim(),
          studentId: _studentIdController.text.trim(),
        );
    if (!mounted) return;

    final result = ref.read(authProvider);
    if (result.isAuthenticated) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.infoMessage ?? 'Account created successfully.',
            ),
            backgroundColor: result.profileSyncPending
                ? AppColors.lost
                : AppColors.found,
          ),
        );
      context.go('/');
    } else if (result.infoMessage != null) {
      final email = _emailController.text.trim();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.infoMessage!)));
      context.go('/verify-email?email=${Uri.encodeComponent(email)}');
    } else if (result.error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(result.error!),
            backgroundColor: AppColors.lost,
          ),
        );
    }
  }

  Future<void> _onGoogleSignIn() async {
    if (ref.read(authProvider).isLoading) return;
    await ref.read(authProvider.notifier).signInWithGoogle();
    if (!mounted) return;
    final authState = ref.read(authProvider);
    if (authState.isAuthenticated) {
      context.go('/');
      return;
    }
    final error = authState.error;
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppColors.lost),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authProvider).isLoading;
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
                  _buildHero(context),
                  _buildFormCard(isLoading),
                  const SizedBox(height: 18),
                  _signInLink(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).width < 380 ? 410 : 340,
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
                          AppColors.background.withValues(alpha: 0.48),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 6, 0, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: PressScale(
                    child: Material(
                      color: AppColors.primaryLight,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Back to sign in',
                        onPressed: () => context.pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: _ink,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(child: _brand()),
                const Spacer(),
                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Create\n',
                        style: TextStyle(color: _ink),
                      ),
                      TextSpan(
                        text: 'Your Account',
                        style: TextStyle(color: _purple),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Join our campus community and help make it safer.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: 78,
                  height: 5,
                  alignment: Alignment.centerLeft,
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
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.asset(
            'assets/richtrieve_logo.png',
            width: 50,
            height: 50,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 2),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'RICH',
                style: TextStyle(color: _ink),
              ),
              TextSpan(
                text: 'trieve',
                style: TextStyle(color: _purple),
              ),
            ],
          ),
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const Text(
          'Report  •  Find  •  Reconnect',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildFormCard(bool isLoading) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C25275B),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final firstName = AuthTextField(
                  controller: _firstNameController,
                  hint: 'First Name',
                  icon: Icons.person_rounded,
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      Validators.validateNotEmpty(value, 'First name'),
                );
                final lastName = AuthTextField(
                  controller: _lastNameController,
                  hint: 'Last Name',
                  icon: Icons.person_rounded,
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      Validators.validateNotEmpty(value, 'Last name'),
                );

                if (constraints.maxWidth < 420) {
                  return Column(
                    children: [firstName, const SizedBox(height: 12), lastName],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: firstName),
                    const SizedBox(width: 12),
                    Expanded(child: lastName),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _studentIdController,
              hint: 'Student ID',
              icon: Icons.badge_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.validateNotEmpty(value, 'Student ID'),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _emailController,
              hint: 'Email Address',
              icon: Icons.mail_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.validateEmail,
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _usernameController,
              hint: 'Username',
              icon: Icons.alternate_email_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.validateNotEmpty(value, 'Username'),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _passwordController,
              hint: 'Password',
              icon: Icons.lock_rounded,
              textInputAction: TextInputAction.next,
              onChanged: (value) =>
                  setState(() => _passwordMeetsMinimum = value.length >= 6),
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
            const SizedBox(height: 12),
            AuthTextField(
              controller: _confirmPasswordController,
              hint: 'Confirm Password',
              icon: Icons.lock_rounded,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _onRegister(),
              obscureText: _obscureConfirmPassword,
              validator: (value) {
                final requiredError = Validators.validatePassword(value);
                if (requiredError != null) return requiredError;
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
              suffixIcon: IconButton(
                tooltip: _obscureConfirmPassword
                    ? 'Show password'
                    : 'Hide password',
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _passwordRequirements(),
            const SizedBox(height: 16),
            _primaryButton(isLoading),
            const SizedBox(height: 18),
            _divider(),
            const SizedBox(height: 14),
            SocialLoginButton(
              text: 'Continue with Google',
              iconWidget: const GoogleLogo(),
              onPressed: isLoading ? null : _onGoogleSignIn,
            ),
          ],
        ),
      ),
    );
  }

  Widget _passwordRequirements() {
    final statusColor = _passwordMeetsMinimum
        ? AppColors.found
        : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            _passwordMeetsMinimum
                ? Icons.check_circle_outline_rounded
                : Icons.verified_user_outlined,
            color: statusColor,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _passwordMeetsMinimum
                      ? 'Password requirement met'
                      : 'Password Requirements',
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Use at least 6 characters.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(bool isLoading) {
    return PrimaryButton(
      text: 'Create Account',
      icon: Icons.arrow_forward_rounded,
      isLoading: isLoading,
      onPressed: _onRegister,
      height: 58,
    );
  }

  Widget _divider() {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'or continue with',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }

  Widget _signInLink(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Already have an account? ',
          style: TextStyle(color: _ink, fontSize: 14),
        ),
        PressScale(
          child: TextButton(
            onPressed: () => context.pop(),
            style: TextButton.styleFrom(
              foregroundColor: _purple,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            child: const Text('Sign In  →'),
          ),
        ),
      ],
    );
  }
}
