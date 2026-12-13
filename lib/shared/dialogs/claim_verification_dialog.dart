import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../widgets/primary_button.dart';

Future<void> showClaimVerificationDialog(
  BuildContext context, {
  required String itemTitle,
  required Future<void> Function(String ownershipDetails) onSuccess,
}) {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.foundBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.found,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Ownership Verification',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'To prevent fraudulent claims on "$itemTitle", please describe an identifying detail NOT visible in the photos (e.g. lock-screen wallpaper, specific scratches, interior markings, or keychain charms).',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                maxLines: 3,
                validator: (val) {
                  if (val == null || val.trim().length < 8) {
                    return 'Please provide more detail to verify your claim (min 8 chars).';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  hintText: 'e.g. "Inside wallet flap there is a library card for Alex"',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                text: 'Send Verification to Finder',
                icon: Icons.send_rounded,
                onPressed: () async {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.of(ctx).pop();
                    await onSuccess(controller.text.trim());
                  }
                },
              ),
            ],
          ),
        ),
      );
    },
  ).whenComplete(controller.dispose);
}
