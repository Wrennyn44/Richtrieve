import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../state/auth_provider.dart';
import '../widgets/auth_text_field.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isLoading ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final updated = await ref
        .read(authProvider.notifier)
        .updatePassword(password: _passwordController.text);
    if (!mounted) return;

    final state = ref.read(authProvider);
    if (updated) {
      await ref.read(authProvider.notifier).clearRecoverySession();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Password updated successfully. Sign in with your new password.',
            ),
            backgroundColor: AppColors.found,
          ),
        );
      context.go('/login');
      return;
    }

    if (state.error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(state.error!),
            backgroundColor: AppColors.lost,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isAuthorized =
        authState.recoveryVerified && authState.recoverySessionValid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('Create New Password'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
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
                child: isAuthorized
                    ? _buildPasswordForm(authState)
                    : _buildUnauthorizedState(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnauthorizedState(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: 48,
          color: AppColors.primary,
        ),
        const SizedBox(height: 16),
        const Text(
          'Verification Required',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.deepNavy,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Verify your 6-digit email code before creating a new password.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          text: 'Go to Forgot Password',
          onPressed: () => context.go('/forgot-password'),
        ),
      ],
    );
  }

  Widget _buildPasswordForm(AuthState authState) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.password_rounded,
                color: AppColors.primary,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Create New Password',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.deepNavy,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use at least 8 characters including a letter and a number.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          AuthTextField(
            controller: _passwordController,
            hint: 'New password',
            icon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.next,
            obscureText: _obscurePassword,
            validator: Validators.validateStrongPassword,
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
          const SizedBox(height: 14),
          AuthTextField(
            controller: _confirmPasswordController,
            hint: 'Confirm new password',
            icon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.done,
            obscureText: _obscureConfirmPassword,
            validator: (value) {
              if (value != _passwordController.text) {
                return 'Passwords do not match';
              }
              return Validators.validateStrongPassword(value);
            },
            onFieldSubmitted: (_) => _submit(),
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
          if (authState.error != null) ...[
            const SizedBox(height: 12),
            Text(
              authState.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.lost,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 22),
          PrimaryButton(
            text: 'Update Password',
            onPressed: authState.isLoading ? null : _submit,
            isLoading: authState.isLoading,
          ),
        ],
      ),
    );
  }
}
