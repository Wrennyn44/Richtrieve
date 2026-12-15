import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../submission/data/services/supabase_storage_api.dart';
import '../models/admin_item_record.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminVerificationScreen extends ConsumerWidget {
  const AdminVerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(adminItemsProvider);
    return itemsAsync.when(
      loading: () => const AdminLoadState(isLoading: true),
      error: (error, _) => AdminLoadState(
        isLoading: false,
        error: error,
        onRetry: () => ref.invalidate(adminItemsProvider),
      ),
      data: (items) {
        final pending = items
            .where((record) => record.identityStatus.toLowerCase() == 'pending')
            .toList();
        return Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: 'Ownership verification',
                subtitle: 'Review the submitted student ID and verify the report owner.',
                trailing: AdminStatusPill(status: '${pending.length} pending'),
              ),
              Expanded(
                child: pending.isEmpty
                    ? const AdminLoadState(
                        isLoading: false,
                        emptyMessage: 'There are no identity verification requests to review.',
                      )
                    : ListView.separated(
                        itemCount: pending.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) =>
                            _VerificationCard(record: pending[index]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VerificationCard extends ConsumerWidget {
  const _VerificationCard({required this.record});

  final AdminItemRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AdminPanelCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final image = _StudentIdPreview(
            url: record.studentIdImageUrl,
            storageKey: record.studentIdImageKey,
          );
          final details = _VerificationDetails(record: record);
          if (constraints.maxWidth < 650) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                const SizedBox(height: 16),
                image,
                const SizedBox(height: 18),
                _VerificationActions(record: record),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: details),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: image),
              const SizedBox(width: 24),
              _VerificationActions(record: record),
            ],
          );
        },
      ),
    );
  }
}

class _VerificationDetails extends StatelessWidget {
  const _VerificationDetails({required this.record});

  final AdminItemRecord record;

  @override
  Widget build(BuildContext context) {
    final item = record.item;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _DetailText(label: 'Submitted name', value: record.studentIdName),
        _DetailText(label: 'Reporter', value: item.userName),
        _DetailText(
          label: 'Email',
          value: record.reporterEmail.isEmpty
              ? 'Not provided'
              : record.reporterEmail,
        ),
        _DetailText(label: 'User ID', value: item.userId),
        const SizedBox(height: 8),
        AdminStatusPill(status: record.identityStatus),
      ],
    );
  }
}

class _DetailText extends StatelessWidget {
  const _DetailText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Text(
      '$label: $value',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}

class _StudentIdPreview extends ConsumerWidget {
  const _StudentIdPreview({required this.url, required this.storageKey});

  final String? url;
  final String? storageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (storageKey?.startsWith('student-ids/') == true) {
      final download = ref.watch(privateImageUrlProvider(storageKey!));
      return download.when(
        loading: () => const SizedBox(
          height: 150,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => const SizedBox(
          height: 150,
          child: Center(child: Text('Student ID image could not be loaded')),
        ),
        data: (signedUrl) => _image(
          context,
          signedUrl,
          onRetry: () => ref.invalidate(privateImageUrlProvider(storageKey!)),
        ),
      );
    }
    return _image(context, url);
  }

  Widget _image(
    BuildContext context,
    String? imageUrl, {
    VoidCallback? onRetry,
  }) {
    return InkWell(
      onTap: imageUrl == null ? null : () => _showPreview(context, imageUrl),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: imageUrl == null
            ? const Center(child: Text('No student ID image provided'))
            : Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Center(
                  child: onRetry == null
                      ? const Text('Student ID image could not be loaded')
                      : TextButton(
                          onPressed: onRetry,
                          child: const Text('Image unavailable. Retry'),
                        ),
                ),
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : const Center(child: CircularProgressIndicator()),
              ),
      ),
    );
  }

  void _showPreview(BuildContext context, String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: InteractiveViewer(
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox(
                height: 300,
                child: Center(child: Text('Image could not be loaded.')),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerificationActions extends ConsumerWidget {
  const _VerificationActions({required this.record});

  final AdminItemRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton.icon(
          onPressed: () => _review(context, ref, 'verified'),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Approve'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _review(context, ref, 'rejected'),
          icon: const Icon(Icons.close_rounded),
          label: const Text('Reject'),
        ),
      ],
    );
  }

  Future<void> _review(
    BuildContext context,
    WidgetRef ref,
    String decision,
  ) async {
    final approved = decision == 'verified';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(approved ? 'Approve identity?' : 'Reject identity?'),
        content: Text(
          'This will mark the submitted identity for "${record.item.title}" as ${approved ? 'verified' : 'rejected'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(approved ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(adminServiceProvider)
          .setIdentityStatus(record.item.id, decision);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update identity status: $error')),
      );
    }
  }
}
