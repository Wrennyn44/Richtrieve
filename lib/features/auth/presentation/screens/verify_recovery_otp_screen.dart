import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../state/auth_provider.dart';

class VerifyRecoveryOtpScreen extends ConsumerStatefulWidget {
  const VerifyRecoveryOtpScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<VerifyRecoveryOtpScreen> createState() =>
      _VerifyRecoveryOtpScreenState();
}

class _VerifyRecoveryOtpScreenState
    extends ConsumerState<VerifyRecoveryOtpScreen> {
  static const int _otpLength = 6;

  final List<TextEditingController> _controllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(
    _otpLength,
    (_) => FocusNode(),
  );

  int _resendCooldown = 60;
  Timer? _cooldownTimer;
  String? _localError;

  String get _email {
    final fromWidget = widget.initialEmail.trim();
    if (fromWidget.isNotEmpty) return fromWidget;
    return ref.read(authProvider).recoveryEmail ?? '';
  }

  String get _otpCode => _controllers.map((c) => c.text.trim()).join();

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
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

  void _onDigitChanged(int index, String value) {
    if (_localError != null) {
      setState(() => _localError = null);
    }

    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      // Support pasting the complete 6-digit OTP into any box.
      for (var i = 0; i < _otpLength; i++) {
        _controllers[i].text = i < digits.length ? digits[i] : '';
      }
      final nextIndex = digits.length >= _otpLength
          ? _otpLength - 1
          : digits.length;
      _focusNodes[nextIndex].requestFocus();
      setState(() {});
      return;
    }

    _controllers[index].text = digits;
    _controllers[index].selection = TextSelection.collapsed(
      offset: digits.length,
    );

    if (digits.isNotEmpty && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    setState(() {});
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _verifyOtp() async {
    if (ref.read(authProvider).isLoading) return;

    final email = _email;
    final emailError = Validators.validateEmail(email);
    if (emailError != null) {
      setState(() => _localError = emailError);
      return;
    }

    final code = _otpCode;
    final otpError = Validators.validateOtp(code);
    if (otpError != null) {
      setState(() => _localError = otpError);
      return;
    }

    final verified = await ref
        .read(authProvider.notifier)
        .verifyPasswordResetOtp(email: email, token: code);
    if (!mounted) return;

    if (verified) {
      context.go('/reset-password');
      return;
    }

    final error = ref.read(authProvider).error;
    if (error != null) {
      setState(() => _localError = error);
    }
  }

  Future<void> _resendCode() async {
    if (_resendCooldown > 0 || ref.read(authProvider).isLoading) return;
    final email = _email;
    final emailError = Validators.validateEmail(email);
    if (emailError != null) {
      setState(() => _localError = emailError);
      return;
    }

    final sent = await ref
        .read(authProvider.notifier)
        .sendPasswordResetEmail(email: email);
    if (!mounted) return;

    if (sent) {
      for (final controller in _controllers) {
        controller.clear();
      }
      _focusNodes.first.requestFocus();
      _startCooldown();
      setState(() => _localError = null);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'A new 6-digit verification code request was accepted.',
            ),
            backgroundColor: AppColors.primary,
          ),
        );
    } else {
      final error = ref.read(authProvider).error;
      if (error != null) {
        setState(() => _localError = error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final email = _email;
    final errorMessage = _localError ?? authState.error;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.deepNavy),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/forgot-password'),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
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
                          Icons.mark_email_read_rounded,
                          color: AppColors.primary,
                          size: 34,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Enter Verification Code',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.deepNavy,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email.isNotEmpty
                          ? 'Enter the 6-digit code sent to $email'
                          : 'Enter the 6-digit code sent to your email address.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: List.generate(_otpLength, (index) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: index == 0 ? 0 : 4,
                              right: index == _otpLength - 1 ? 0 : 4,
                            ),
                            child: Focus(
                              onKeyEvent: (_, event) =>
                                  _handleKeyEvent(index, event),
                              child: TextFormField(
                                controller: _controllers[index],
                                focusNode: _focusNodes[index],
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.deepNavy,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(6),
                                ],
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.surfaceVariant,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                onChanged: (val) => _onDigitChanged(index, val),
                                onFieldSubmitted: (_) {
                                  if (index == _otpLength - 1) {
                                    _verifyOtp();
                                  }
                                },
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.lost,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    PrimaryButton(
                      text: 'Verify Code',
                      isLoading: authState.isLoading,
                      onPressed: authState.isLoading ? null : _verifyOtp,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          "Didn't receive a code? ",
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        TextButton(
                          onPressed:
                              (_resendCooldown > 0 || authState.isLoading)
                              ? null
                              : _resendCode,
                          child: Text(
                            _resendCooldown > 0
                                ? 'Resend in ${_resendCooldown}s'
                                : 'Resend Code',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
