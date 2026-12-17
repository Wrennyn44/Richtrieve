import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../feed/data/models/item_model.dart';
import '../models/admin_item_record.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminLostReportVerificationScreen extends ConsumerStatefulWidget {
  const AdminLostReportVerificationScreen({super.key});

  @override
  ConsumerState<AdminLostReportVerificationScreen> createState() =>
      _AdminLostReportVerificationScreenState();
}

class _AdminLostReportVerificationScreenState
    extends ConsumerState<AdminLostReportVerificationScreen> {
  final _searchController = TextEditingController();
  String _statusFilter = 'pending';
  String _categoryFilter = 'All categories';
  String _dateFilter = 'All dates';
  bool _newestFirst = true;
  String _query = '';

  static const _statusOptions = [
    ('all', 'All'),
    ('pending', 'Pending'),
    ('under_review', 'Under Review'),
    ('approved', 'Approved'),
    ('needs_revision', 'Needs Revision'),
    ('rejected', 'Rejected'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recordsAsync = ref.watch(adminItemsProvider);
    return recordsAsync.when(
      loading: () => const AdminLoadState(isLoading: true),
      error: (error, _) => AdminLoadState(
        isLoading: false,
        error: error,
        onRetry: () => ref.invalidate(adminItemsProvider),
      ),
      data: (records) {
        final lostRecords = records
            .where((r) => r.item.type == ItemType.lost)
            .where((r) => r.approvalStatus != 'removed')
            .toList();

        final categories = <String>{
          'All categories',
          for (final r in lostRecords) r.item.category,
        }.toList();
        if (!categories.contains(_categoryFilter)) {
          _categoryFilter = 'All categories';
        }

        final filtered = lostRecords.where(_matches).toList()
          ..sort(
            (a, b) => _newestFirst
                ? b.item.reportedAt.compareTo(a.item.reportedAt)
                : a.item.reportedAt.compareTo(b.item.reportedAt),
          );

        final pendingCount = lostRecords
            .where((r) => r.approvalStatus == 'pending')
            .length;

        return Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: 'Lost Item Report Verification',
                subtitle: 'Review, verify, approve, reject, or request revisions on submitted lost-item reports.',
                trailing: AdminStatusPill(status: '$pendingCount pending'),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (value, label) in _statusOptions)
                    ChoiceChip(
                      label: Text(label),
                      selected: _statusFilter == value,
                      onSelected: (_) => setState(() => _statusFilter = value),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AdminSearchField(
                    controller: _searchController,
                    hint: 'Search item name or reporting user',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  DropdownButton<String>(
                    value: _categoryFilter,
                    items: categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _categoryFilter = value);
                      }
                    },
                  ),
                  DropdownButton<String>(
                    value: _dateFilter,
                    items: const [
                      DropdownMenuItem(
                        value: 'All dates',
                        child: Text('All dates'),
                      ),
                      DropdownMenuItem(value: 'Today', child: Text('Today')),
                      DropdownMenuItem(
                        value: 'Last 7 days',
                        child: Text('Last 7 days'),
                      ),
                      DropdownMenuItem(
                        value: 'Last 30 days',
                        child: Text('Last 30 days'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _dateFilter = value);
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _newestFirst = !_newestFirst),
                    icon: const Icon(Icons.swap_vert_rounded, size: 18),
                    label: Text(_newestFirst ? 'Newest first' : 'Oldest first'),
                  ),
                  Text('${filtered.length} reports'),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: filtered.isEmpty
                    ? AdminLoadState(
                        isLoading: false,
                        emptyMessage: lostRecords.isEmpty
                            ? 'No lost item reports have been submitted yet.'
                            : 'No lost item reports match these filters.',
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _LostReportCard(
                          record: filtered[index],
                          onOpenDetails: () =>
                              _openDetailsModal(context, filtered[index]),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  bool _matches(AdminItemRecord record) {
    if (_statusFilter != 'all' && record.approvalStatus != _statusFilter) {
      return false;
    }
    if (_categoryFilter != 'All categories' &&
        record.item.category != _categoryFilter) {
      return false;
    }
    final now = DateTime.now();
    final reported = record.item.reportedAt.toLocal();
    if (_dateFilter == 'Today') {
      if (reported.year != now.year ||
          reported.month != now.month ||
          reported.day != now.day) {
        return false;
      }
    } else if (_dateFilter == 'Last 7 days') {
      if (now.difference(reported).inDays > 7) {
        return false;
      }
    } else if (_dateFilter == 'Last 30 days') {
      if (now.difference(reported).inDays > 30) {
        return false;
      }
    }

    final q = _query.trim().toLowerCase();
    if (q.isEmpty) {
      return true;
    }
    return record.item.title.toLowerCase().contains(q) ||
        record.item.userName.toLowerCase().contains(q) ||
        record.reporterEmail.toLowerCase().contains(q) ||
        record.item.category.toLowerCase().contains(q);
  }

  void _openDetailsModal(BuildContext context, AdminItemRecord record) {
    showDialog<void>(
      context: context,
      builder: (_) => _LostReportDetailDialog(record: record),
    );
  }
}

class _LostReportCard extends StatelessWidget {
  const _LostReportCard({required this.record, required this.onOpenDetails});

  final AdminItemRecord record;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final item = record.item;
    final theme = Theme.of(context);
    return AdminPanelCard(
      child: InkWell(
        onTap: onOpenDetails,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ReportThumbnail(url: item.imageUrl),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      AdminStatusPill(status: item.approvalStatusLabel),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Category: ${item.category}',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        'Reporter: ${item.userName}',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        'Location: ${item.locationName}',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        'Submitted: ${DateFormat.yMMMd().add_jm().format(item.reportedAt.toLocal())}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.tonal(
              onPressed: onOpenDetails,
              child: const Text('Review'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportThumbnail extends StatelessWidget {
  const _ReportThumbnail({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 80,
        height: 80,
        color: colorScheme.surfaceContainerHighest,
        child: url == null || url!.isEmpty
            ? Icon(Icons.image_outlined, color: colorScheme.onSurfaceVariant)
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.broken_image_outlined,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
      ),
    );
  }
}

class _LostReportDetailDialog extends ConsumerStatefulWidget {
  const _LostReportDetailDialog({required this.record});

  final AdminItemRecord record;

  @override
  ConsumerState<_LostReportDetailDialog> createState() =>
      _LostReportDetailDialogState();
}

class _LostReportDetailDialogState
    extends ConsumerState<_LostReportDetailDialog> {
  bool _submitting = false;
  late Future<List<Map<String, dynamic>>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = ref
        .read(adminServiceProvider)
        .getItemModerationHistory(widget.record.item.id);
  }

  Future<void> _executeAction(String action, {String? reason}) async {
    if (_submitting) {
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(adminServiceProvider)
          .moderateLostReport(widget.record.item.id, action, reason: reason);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_successMessage(action)),
          backgroundColor: action == 'approve'
              ? AppTokens.found
              : AppTokens.primary,
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Action failed: $error'),
          backgroundColor: AppTokens.lost,
        ),
      );
    }
  }

  String _successMessage(String action) => switch (action) {
    'under_review' => 'Report marked as Under Review.',
    'approve' => 'Report approved and published to public listings.',
    'reject' => 'Report rejected and reporter notified.',
    'request_revision' => 'Revision requested and reporter notified.',
    _ => 'Report updated.',
  };

  Future<void> _confirmApprove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve lost item report?'),
        content: const Text(
          'This will verify the report, make it publicly visible in the lost-item listings, and notify the reporting user.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _executeAction('approve');
    }
  }

  Future<void> _promptReasonAndConfirm({
    required String action,
    required String title,
    required String hint,
    required String confirmLabel,
  }) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: hint,
              border: const OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Please provide remarks before continuing.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(context).pop(controller.text.trim());
              }
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason != null && reason.isNotEmpty) {
      await _executeAction(action, reason: reason);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.record.item;
    final theme = Theme.of(context);
    final hasImage = item.imageUrl != null && item.imageUrl!.isNotEmpty;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  AdminStatusPill(status: item.approvalStatusLabel),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasImage) ...[
                        GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                              child: InteractiveViewer(
                                child: Image.network(item.imageUrl!),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: Image.network(
                                item.imageUrl!,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap image to preview full size',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                      ],
                      _DetailRow(label: 'Category', value: item.category),
                      _DetailRow(
                        label: 'Description',
                        value: item.description.isEmpty
                            ? '—'
                            : item.description,
                      ),
                      _DetailRow(
                        label: 'Last known location',
                        value: item.locationName,
                      ),
                      _DetailRow(
                        label: 'Date lost',
                        value: DateFormat.yMMMd().format(
                          (item.dateLost ?? item.reportedAt).toLocal(),
                        ),
                      ),
                      _DetailRow(
                        label: 'Additional details',
                        value: item.additionalDetails.isEmpty
                            ? '—'
                            : item.additionalDetails,
                      ),
                      _DetailRow(label: 'Reporter name', value: item.userName),
                      _DetailRow(
                        label: 'Reporter email',
                        value: widget.record.reporterEmail.isEmpty
                            ? '—'
                            : widget.record.reporterEmail,
                      ),
                      _DetailRow(
                        label: 'Submitted at',
                        value: DateFormat.yMMMd().add_jm().format(
                          item.reportedAt.toLocal(),
                        ),
                      ),
                      if (item.adminRemarks != null &&
                          item.adminRemarks!.isNotEmpty)
                        _DetailRow(
                          label: 'Previous remarks',
                          value: item.adminRemarks!,
                        ),
                      const SizedBox(height: 16),
                      Text(
                        'Review history',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: _historyFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const LinearProgressIndicator();
                          }
                          final events = snapshot.data ?? const [];
                          if (events.isEmpty) {
                            return Text(
                              'No review actions recorded yet.',
                              style: theme.textTheme.bodySmall,
                            );
                          }
                          return Column(
                            children: [
                              for (final event in events)
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.history_rounded,
                                    size: 18,
                                  ),
                                  title: Text(
                                    (event['action'] as String? ?? '')
                                        .replaceAll('_', ' ')
                                        .toUpperCase(),
                                  ),
                                  subtitle: event['reason'] != null
                                      ? Text(event['reason'] as String)
                                      : null,
                                  trailing: event['created_at'] is String
                                      ? Text(
                                          DateFormat.MMMd().add_jm().format(
                                            DateTime.parse(
                                              event['created_at'] as String,
                                            ).toLocal(),
                                          ),
                                          style: theme.textTheme.bodySmall,
                                        )
                                      : null,
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.end,
                children: [
                  if (widget.record.approvalStatus == 'pending')
                    OutlinedButton.icon(
                      onPressed: _submitting
                          ? null
                          : () => _executeAction('under_review'),
                      icon: const Icon(Icons.manage_search_rounded),
                      label: const Text('Mark Under Review'),
                    ),
                  OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _promptReasonAndConfirm(
                            action: 'request_revision',
                            title: 'Request Revision',
                            hint: 'Explain what information is missing or needs correction...',
                            confirmLabel: 'Request Revision',
                          ),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Request Revision'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _promptReasonAndConfirm(
                            action: 'reject',
                            title: 'Reject Report',
                            hint: 'Provide a clear reason for rejecting this report...',
                            confirmLabel: 'Reject Report',
                          ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTokens.lost,
                    ),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Reject'),
                  ),
                  if (widget.record.approvalStatus != 'approved')
                    FilledButton.icon(
                      onPressed: _submitting ? null : _confirmApprove,
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Approve'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
