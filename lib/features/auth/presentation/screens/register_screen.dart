import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/buttons/press_scale.dart';
import '../state/auth_provider.dart';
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
  final _confirmEmailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _confirmEmailFieldKey = GlobalKey<FormFieldState<String>>();
  final _confirmPasswordFieldKey = GlobalKey<FormFieldState<String>>();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  static const _ink = AppColors.deepNavy;
  static const _purple = AppColors.primary;
  static const _passwordRequirementLabels = [
    'At least 8 characters',
    'One uppercase letter (A–Z)',
    'One lowercase letter (a–z)',
    'One digit (0–9)',
    'One symbol (!@#\$%^&*)',
  ];

  @override
  void initState() {
    super.initState();
    for (final controller in [
      _firstNameController,
      _lastNameController,
      _studentIdController,
      _emailController,
      _confirmEmailController,
      _usernameController,
      _passwordController,
      _confirmPasswordController,
    ]) {
      controller.addListener(_onRegistrationInputChanged);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _firstNameController,
      _lastNameController,
      _studentIdController,
      _emailController,
      _confirmEmailController,
      _usernameController,
      _passwordController,
      _confirmPasswordController,
    ]) {
      controller.removeListener(_onRegistrationInputChanged);
    }
    _firstNameController.dispose();
    _lastNameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    _confirmEmailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  List<bool> _getPasswordRequirementResults(String password) {
    return [
      password.length >= 8,
      RegExp(r'[A-Z]').hasMatch(password),
      RegExp(r'[a-z]').hasMatch(password),
      RegExp(r'[0-9]').hasMatch(password),
      RegExp(r'[!@#$%^&*]').hasMatch(password),
    ];
  }

  List<bool> get _passwordRequirementResults =>
      _getPasswordRequirementResults(_passwordController.text);

  bool get _passwordMeetsRequirements =>
      _passwordRequirementResults.every((isMet) => isMet);

  String? _validateRegistrationPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (!_getPasswordRequirementResults(value).every((isMet) => isMet)) {
      return 'Password must meet all listed requirements';
    }
    return null;
  }

  bool get _canSubmit {
    final email = _emailController.text.trim().toLowerCase();
    return _firstNameController.text.trim().isNotEmpty &&
        _lastNameController.text.trim().isNotEmpty &&
        _studentIdController.text.trim().isNotEmpty &&
        _usernameController.text.trim().isNotEmpty &&
        Validators.validateEmail(email) == null &&
        email == _confirmEmailController.text.trim().toLowerCase() &&
        _passwordMeetsRequirements &&
        _passwordController.text == _confirmPasswordController.text;
  }

  void _onRegistrationInputChanged() {
    if (!mounted) return;
    if (_confirmEmailController.text.isNotEmpty) {
      _confirmEmailFieldKey.currentState?.validate();
    }
    if (_confirmPasswordController.text.isNotEmpty) {
      _confirmPasswordFieldKey.currentState?.validate();
    }
    setState(() {});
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
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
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
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFF0EFF6), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1725275B),
            blurRadius: 32,
            offset: Offset(0, 14),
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
                final firstName = _RegistrationField(
                  controller: _firstNameController,
                  label: 'First Name',
                  hint: 'Enter your first name',
                  icon: Icons.person_rounded,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      Validators.validateNotEmpty(value, 'First name'),
                );
                final lastName = _RegistrationField(
                  controller: _lastNameController,
                  label: 'Last Name',
                  hint: 'Enter your last name',
                  icon: Icons.person_rounded,
                  textCapitalization: TextCapitalization.words,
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
            const SizedBox(height: 14),
            _RegistrationField(
              controller: _studentIdController,
              label: 'Student ID',
              hint: 'Enter your student ID',
              icon: Icons.badge_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.validateNotEmpty(value, 'Student ID'),
            ),
            const SizedBox(height: 14),
            _RegistrationField(
              controller: _emailController,
              label: 'Email Address',
              hint: 'Enter your email address',
              icon: Icons.mail_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.validateEmail,
            ),
            const SizedBox(height: 14),
            _RegistrationField(
              fieldKey: _confirmEmailFieldKey,
              controller: _confirmEmailController,
              label: 'Confirm Email Address',
              hint: 'Re-enter your email address',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final emailError = Validators.validateEmail(value);
                if (emailError != null) return emailError;
                if (value!.trim().toLowerCase() !=
                    _emailController.text.trim().toLowerCase()) {
                  return 'Email addresses do not match';
                }
                return null;
              },
              autovalidateMode: AutovalidateMode.onUserInteraction,
            ),
            const SizedBox(height: 14),
            _RegistrationField(
              controller: _usernameController,
              label: 'Username',
              hint: 'Choose a username',
              icon: Icons.alternate_email_rounded,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.validateNotEmpty(value, 'Username'),
            ),
            const SizedBox(height: 14),
            _RegistrationField(
              controller: _passwordController,
              label: 'Password',
              hint: 'Create a strong password',
              icon: Icons.lock_rounded,
              textInputAction: TextInputAction.next,
              obscureText: _obscurePassword,
              validator: _validateRegistrationPassword,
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
            const SizedBox(height: 10),
            _passwordStrengthIndicator(),
            const SizedBox(height: 14),
            _passwordRequirements(),
            const SizedBox(height: 14),
            _RegistrationField(
              fieldKey: _confirmPasswordFieldKey,
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              hint: 'Enter your password again',
              icon: Icons.lock_rounded,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _onRegister(),
              obscureText: _obscureConfirmPassword,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Confirm password is required';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return _validateRegistrationPassword(_passwordController.text);
              },
              autovalidateMode: AutovalidateMode.onUserInteraction,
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
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _passwordMeetsRequirements
                  ? _passwordSuccessCard()
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 18),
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4DEFF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.shield_rounded,
              color: AppColors.primary,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Password requirements',
                  style: TextStyle(
                    color: AppColors.deepNavy,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                ...List.generate(_passwordRequirementLabels.length, (index) {
                  final isMet = _passwordRequirementResults[index];
                  final color = isMet ? AppColors.found : AppColors.textMuted;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: Icon(
                            isMet
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            key: ValueKey<bool>(isMet),
                            color: color,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _passwordRequirementLabels[index],
                            style: TextStyle(
                              color: isMet
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              fontSize: 12.5,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _passwordStrengthIndicator() {
    final results = _passwordRequirementResults;
    final score = results.where((isMet) => isMet).length;
    final hasPassword = _passwordController.text.isNotEmpty;
    final isStrong = score == results.length;
    final isFair = score >= 3 && !isStrong;
    final color = !hasPassword
        ? AppColors.textMuted
        : isStrong
        ? AppColors.found
        : isFair
        ? const Color(0xFFE38A28)
        : AppColors.lost;
    final label = !hasPassword
        ? 'Not set'
        : isStrong
        ? 'Strong'
        : isFair
        ? 'Fair'
        : 'Weak';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Password strength',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text(
                label,
                key: ValueKey<String>(label),
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: score / results.length,
            minHeight: 5,
            backgroundColor: AppColors.surfaceVariant,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _passwordSuccessCard() {
    return Container(
      key: const ValueKey<String>('password-success'),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.foundBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.found.withValues(alpha: 0.18)),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_rounded, color: AppColors.found, size: 34),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Password requirements met',
                  style: TextStyle(
                    color: AppColors.found,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Your password is strong and secure.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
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
    final enabled = _canSubmit && !isLoading;
    final showGradient = _canSubmit || isLoading;
    return SizedBox(
      height: 60,
      child: PressScale(
        enabled: enabled,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: showGradient
                  ? const [Color(0xFF6848E8), Color(0xFF5035CE)]
                  : const [Color(0xFFB8B3CB), Color(0xFFA9A3BE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.26),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : const [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? _onRegister : null,
              borderRadius: BorderRadius.circular(18),
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 23,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Create Account',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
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

class _RegistrationField extends StatefulWidget {
  const _RegistrationField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.onFieldSubmitted,
    this.obscureText = false,
    this.suffixIcon,
    this.fieldKey,
    this.autovalidateMode,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final bool obscureText;
  final Widget? suffixIcon;
  final GlobalKey<FormFieldState<String>>? fieldKey;
  final AutovalidateMode? autovalidateMode;

  @override
  State<_RegistrationField> createState() => _RegistrationFieldState();
}

class _RegistrationFieldState extends State<_RegistrationField> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: focused ? AppColors.primary : const Color(0xFFE2E2E9),
          width: focused ? 1.7 : 1,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.13),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x090F1230),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: TextFormField(
        key: widget.fieldKey,
        controller: widget.controller,
        focusNode: _focusNode,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        validator: widget.validator,
        autovalidateMode: widget.autovalidateMode,
        onFieldSubmitted: widget.onFieldSubmitted,
        obscureText: widget.obscureText,
        autocorrect: !widget.obscureText,
        enableSuggestions: !widget.obscureText,
        style: const TextStyle(
          color: AppColors.deepNavy,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          labelStyle: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
          floatingLabelStyle: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F5),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                widget.icon,
                color: AppColors.textSecondary,
                size: 21,
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 58,
            minHeight: 58,
          ),
          suffixIcon: widget.suffixIcon,
          filled: true,
          fillColor: Colors.transparent,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 16,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          errorStyle: const TextStyle(
            color: AppColors.lost,
            fontSize: 12,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}
