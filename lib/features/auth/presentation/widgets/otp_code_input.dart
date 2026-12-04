import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';

/// Six-box OTP input widget for email verification codes.
///
/// Supports single-digit auto-advance, backspace navigation, and pasting a
/// full 6-digit code into any box.
class OtpCodeInput extends StatefulWidget {
  const OtpCodeInput({
    super.key,
    required this.onChanged,
    this.onCompleted,
    this.enabled = true,
    this.hasError = false,
  });

  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;
  final bool enabled;
  final bool hasError;

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

class _OtpCodeInputState extends State<OtpCodeInput> {
  static const int _length = 6;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_length, (_) => TextEditingController());
    _focusNodes = List.generate(_length, (index) {
      final node = FocusNode(
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace &&
              _controllers[index].text.isEmpty &&
              index > 0) {
            _controllers[index - 1].clear();
            _focusNodes[index - 1].requestFocus();
            _notifyCode();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
      );
      node.addListener(() {
        if (mounted) setState(() {});
      });
      return node;
    });
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _currentCode => _controllers.map((c) => c.text).join();

  void _notifyCode() {
    final code = _currentCode;
    widget.onChanged(code);
    if (code.length == _length) {
      widget.onCompleted?.call(code);
    }
  }

  void _handleTextChanged(int index, String value) {
    if (_isUpdating) return;
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.isEmpty) {
      _controllers[index].clear();
      _notifyCode();
      return;
    }

    _isUpdating = true;
    try {
      if (digitsOnly.length > 1) {
        // Handle paste or autofill across boxes starting at index (or 0 if full code).
        final startIndex = digitsOnly.length >= _length ? 0 : index;
        for (var i = 0; i < digitsOnly.length && startIndex + i < _length; i++) {
          _controllers[startIndex + i].text = digitsOnly[i];
        }
        final nextFocus = (startIndex + digitsOnly.length).clamp(0, _length - 1);
        _focusNodes[nextFocus].requestFocus();
      } else {
        _controllers[index].text = digitsOnly;
        _controllers[index].selection = const TextSelection.collapsed(offset: 1);
        if (index + 1 < _length) {
          _focusNodes[index + 1].requestFocus();
        } else {
          _focusNodes[index].unfocus();
        }
      }
    } finally {
      _isUpdating = false;
    }
    _notifyCode();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth < 340 ? 6.0 : 10.0;
        return Row(
          children: List.generate(_length, (index) {
            final isFocused = _focusNodes[index].hasFocus;
            final hasValue = _controllers[index].text.isNotEmpty;
            final borderColor = widget.hasError
                ? AppColors.lost
                : isFocused
                    ? AppColors.primary
                    : hasValue
                        ? AppColors.primary.withValues(alpha: 0.45)
                        : AppColors.border;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < _length - 1 ? gap : 0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  height: 58,
                  decoration: BoxDecoration(
                    color: isFocused
                        ? Colors.white
                        : AppColors.surfaceVariant.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: borderColor,
                      width: isFocused ? 2 : 1.4,
                    ),
                    boxShadow: isFocused
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      enabled: widget.enabled,
                      autofocus: index == 0,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      textInputAction: index < _length - 1
                          ? TextInputAction.next
                          : TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      style: const TextStyle(
                        color: AppColors.deepNavy,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (value) => _handleTextChanged(index, value),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
