import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/admin_claim.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminClaimsScreen extends ConsumerStatefulWidget {
  const AdminClaimsScreen({super.key});

  @override
  ConsumerState<AdminClaimsScreen> createState() => _AdminClaimsScreenState();
}

class _AdminClaimsScreenState extends ConsumerState<AdminClaimsScreen> {
  String _filter = 'Pending';

  @override
  Widget build(BuildContext context) {
    final claimsAsync = ref.watch(adminClaimsProvider);
    return claimsAsync.when(
      loading: () => const AdminLoadState(isLoading: true),
      error: (error, _) => AdminLoadState(
        isLoading: false,
        error: error,
        onRetry: () => ref.invalidate(adminClaimsProvider),
      ),
      data: (claims) {
        final shown = claims.where((claim) {
          return _filter == 'All' ||
              claim.status.toLowerCase() == _filter.toLowerCase();
        }).toList();
        return Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'Claim management',
                subtitle: 'Review ownership details submitted by users for found items.',
              ),
              Wrap(
                spacing: 8,
                children: ['Pending', 'Approved', 'Rejected', 'All']
                    .map(
                      (status) => ChoiceChip(
                        label: Text(status),
                        selected: _filter == status,
                        onSelected: (_) => setState(() => _filter = status),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: shown.isEmpty
                    ? AdminLoadState(
                        isLoading: false,
                        emptyMessage: claims.isEmpty
                            ? 'No ownership claims have been submitted.'
                            : 'No claims match this status.',
                      )
                    : ListView.separated(
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) =>
                            _ClaimCard(claim: shown[index]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ClaimCard extends ConsumerWidget {
  const _ClaimCard({required this.claim});

  final AdminClaim claim;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = claim.status.toLowerCase() == 'pending';
    return AdminPanelCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                claim.itemTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                '${claim.claimantName} · ${claim.claimantEmail}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (claim.submittedAt != null)
                Text(
                  'Submitted ${DateFormat.yMMMd().add_jm().format(claim.submittedAt!)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: 8),
              AdminStatusPill(status: claim.status),
            ],
          );
          final buttons = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: () => _showDetails(context),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Review'),
              ),
              if (pending) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Approve claim',
                  onPressed: () => _decide(context, ref, 'Approved'),
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Color(0xFF2E7D5B),
                  ),
                ),
                IconButton(
                  tooltip: 'Reject claim',
                  onPressed: () => _decide(context, ref, 'Rejected'),
                  icon: const Icon(
                    Icons.cancel_outlined,
                    color: Color(0xFFB3261E),
                  ),
                ),
              ],
            ],
          );
          if (constraints.maxWidth < 650) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [details, const SizedBox(height: 14), buttons],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              buttons,
            ],
          );
        },
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Claim for ${claim.itemTitle}'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Claimant: ${claim.claimantName}'),
              Text('Email: ${claim.claimantEmail}'),
              const SizedBox(height: 14),
              const Text(
                'Ownership details',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              SelectableText(claim.ownershipDetails),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    String decision,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$decision ownership claim?'),
        content: Text(
          'This decision will be recorded for the claim on "${claim.itemTitle}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(decision),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(adminServiceProvider).setClaimStatus(claim.id, decision);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update claim: $error')));
    }
  }
}
