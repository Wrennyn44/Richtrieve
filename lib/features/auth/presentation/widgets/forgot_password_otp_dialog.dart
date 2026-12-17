import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../state/auth_provider.dart';
import 'auth_text_field.dart';
import 'otp_code_input.dart';

Future<void> showForgotPasswordOtpDialog(
  BuildContext context, {
  String initialEmail = '',
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ForgotPasswordOtpDialog(initialEmail: initialEmail),
  );
}

enum _RecoveryStep { enterEmail, emailSent }

class ForgotPasswordOtpDialog extends ConsumerStatefulWidget {
  const ForgotPasswordOtpDialog({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordOtpDialog> createState() =>
      _ForgotPasswordOtpDialogState();
}

class _ForgotPasswordOtpDialogState
    extends ConsumerState<ForgotPasswordOtpDialog> {
  final _emailFormKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  _RecoveryStep _step = _RecoveryStep.enterEmail;
  String? _localError;
  String _otpCode = '';
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _sendResetEmail() async {
    if (ref.read(authProvider).isLoading ||
        !(_emailFormKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _localError = null);
    final email = _emailController.text.trim();
    final sent = await ref
        .read(authProvider.notifier)
        .sendPasswordResetEmail(email: email);
    if (!mounted) return;

    if (sent) {
      _startCooldown();
      setState(() => _step = _RecoveryStep.emailSent);
      return;
    }

    setState(() => _localError = ref.read(authProvider).error);
  }

  Future<void> _resendResetEmail() async {
    if (_resendCooldown > 0 || ref.read(authProvider).isLoading) return;
    setState(() => _localError = null);

    final sent = await ref
        .read(authProvider.notifier)
        .sendPasswordResetEmail(email: _emailController.text.trim());
    if (!mounted) return;

    if (sent) {
      _startCooldown();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('A new password reset code request was accepted.'),
            backgroundColor: AppColors.primary,
          ),
        );
    } else {
      setState(() => _localError = ref.read(authProvider).error);
    }
  }

  Future<void> _verifyResetCode() async {
    if (ref.read(authProvider).isLoading) return;
    if (_otpCode.length != 6) {
      setState(
        () => _localError = 'Enter the complete 6-digit verification code.',
      );
      return;
    }

    setState(() => _localError = null);
    final verified = await ref
        .read(authProvider.notifier)
        .verifyPasswordResetOtp(
          email: _emailController.text.trim(),
          token: _otpCode,
        );
    if (!mounted) return;

    if (verified) {
      Navigator.of(context).pop();
      context.go('/reset-password');
      return;
    }

    setState(() => _localError = ref.read(authProvider).error);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final errorText = _localError ?? authState.error;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2425275B),
                blurRadius: 28,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _step == _RecoveryStep.emailSent
                            ? Icons.mark_email_read_rounded
                            : Icons.lock_reset_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: authState.isLoading
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                switch (_step) {
                  _RecoveryStep.enterEmail => _buildEmailStep(
                    authState.isLoading,
                    errorText,
                  ),
                  _RecoveryStep.emailSent => _buildEmailSentStep(
                    authState.isLoading,
                    errorText,
                  ),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailStep(bool isLoading, String? errorText) {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Forgot Password',
            style: TextStyle(
              color: AppColors.deepNavy,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter your registered email address and Supabase will send a 6-digit password reset code.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          AuthTextField(
            controller: _emailController,
            hint: 'Registered email address',
            icon: Icons.email_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.validateEmail,
            onFieldSubmitted: (_) => _sendResetEmail(),
          ),
          if (errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              errorText,
              style: const TextStyle(
                color: AppColors.lost,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          PrimaryButton(
            text: 'Send Reset Email',
            isLoading: isLoading,
            onPressed: isLoading ? null : _sendResetEmail,
          ),
        ],
      ),
    );
  }

  Widget _buildEmailSentStep(bool isLoading, String? errorText) {
    final maskedEmail = maskEmailAddress(_emailController.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Password Reset Email Sent',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.deepNavy,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Enter the 6-digit verification code sent to your email.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              maskedEmail,
              style: const TextStyle(
                color: AppColors.deepNavy,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 12),
          Text(
            errorText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.lost,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 20),
        OtpCodeInput(
          enabled: !isLoading,
          onChanged: (code) {
            setState(() {
              _otpCode = code;
              _localError = null;
            });
          },
          onCompleted: (_) {},
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          text: 'Verify',
          isLoading: isLoading,
          onPressed: isLoading ? null : _verifyResetCode,
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: (_resendCooldown > 0 || isLoading)
                ? null
                : _resendResetEmail,
            child: Text(
              _resendCooldown > 0
                  ? 'Resend Email (${_resendCooldown}s)'
                  : 'Resend Email',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}
