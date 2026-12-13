import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../feed/data/models/item_model.dart';
import '../models/admin_item_record.dart';
import '../services/admin_service.dart';
import '../widgets/admin_common.dart';

class AdminMapVerificationScreen extends ConsumerStatefulWidget {
  const AdminMapVerificationScreen({super.key});

  @override
  ConsumerState<AdminMapVerificationScreen> createState() =>
      _AdminMapVerificationScreenState();
}

class _AdminMapVerificationScreenState
    extends ConsumerState<AdminMapVerificationScreen> {
  String _filter = 'Pending';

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
        final visible = records
            .where((record) => record.approvalStatus != 'removed')
            .where(
              (record) =>
                  _filter == 'All' ||
                  record.approvalStatus.toLowerCase() == _filter.toLowerCase(),
            )
            .toList();
        final pendingCount = records
            .where((record) => record.approvalStatus == 'pending')
            .length;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: 'Map verification',
                subtitle: 'Review location pins before they appear on the public map.',
                trailing: AdminStatusPill(status: '$pendingCount pending'),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final filter in const ['Pending', 'Approved', 'All'])
                    ChoiceChip(
                      label: Text(filter),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: visible.isEmpty
                    ? AdminLoadState(
                        isLoading: false,
                        emptyMessage: 'No $_filter map reports to review.',
                      )
                    : ListView.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) =>
                            _MapReportCard(record: visible[index]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MapReportCard extends ConsumerWidget {
  const _MapReportCard({required this.record});

  final AdminItemRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = record.item;
    final isLost = item.type == ItemType.lost;
    return AdminPanelCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final image = _ItemImagePreview(url: item.imageUrl);
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  AdminStatusPill(status: record.approvalStatus),
                ],
              ),
              const SizedBox(height: 8),
              Text(item.description),
              const SizedBox(height: 8),
              Text('${isLost ? 'Lost' : 'Found'} · ${item.category}'),
              Text('Reported ${DateFormat.yMMMd().format(item.reportedAt)}'),
              Text('Reporter: ${item.userName}'),
              Text('Location: ${item.locationName}'),
              Text(
                'Coordinates: ${item.latitude.toStringAsFixed(6)}, '
                '${item.longitude.toStringAsFixed(6)}',
              ),
              Text('Report status: ${item.isResolved ? 'Resolved' : 'Open'}'),
            ],
          );
          final actions = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (record.approvalStatus != 'approved')
                FilledButton.icon(
                  onPressed: () => _runAction(
                    context,
                    ref,
                    () => ref
                        .read(adminServiceProvider)
                        .approveMapReport(item.id),
                    'approve',
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Approve'),
                ),
              OutlinedButton.icon(
                onPressed: () => _confirmAndRun(
                  context,
                  ref,
                  title: 'Reject map report?',
                  message: 'This pin will remain hidden from the public map.',
                  action: () =>
                      ref.read(adminServiceProvider).rejectMapReport(item.id),
                  actionLabel: 'Reject',
                ),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Reject'),
              ),
              OutlinedButton.icon(
                onPressed: () => _editLocation(context, ref),
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: const Text('Edit location'),
              ),
              TextButton.icon(
                onPressed: () => _confirmAndRun(
                  context,
                  ref,
                  title: 'Remove map report?',
                  message: 'The report will be hidden from the public map. The moderation record will be retained.',
                  action: () => ref
                      .read(adminServiceProvider)
                      .removeMapReport(
                        item.id,
                        reason: 'Removed by administrator',
                      ),
                  actionLabel: 'Remove',
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Remove'),
              ),
            ],
          );

          if (constraints.maxWidth < 720) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                image,
                const SizedBox(height: 14),
                details,
                const SizedBox(height: 16),
                actions,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 190, child: image),
              const SizedBox(width: 20),
              Expanded(child: details),
              const SizedBox(width: 18),
              Flexible(child: actions),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editLocation(BuildContext context, WidgetRef ref) async {
    final locationController = TextEditingController(
      text: record.item.locationName,
    );
    final latitudeController = TextEditingController(
      text: record.item.latitude.toString(),
    );
    final longitudeController = TextEditingController(
      text: record.item.longitude.toString(),
    );
    try {
      final result = await showDialog<_LocationEdit>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Correct pinned location'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Location name'),
                ),
                TextField(
                  controller: latitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Latitude'),
                ),
                TextField(
                  controller: longitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Longitude'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final latitude = double.tryParse(latitudeController.text);
                final longitude = double.tryParse(longitudeController.text);
                if (locationController.text.trim().isEmpty ||
                    latitude == null ||
                    longitude == null ||
                    !latitude.isFinite ||
                    latitude < -90 ||
                    latitude > 90 ||
                    !longitude.isFinite ||
                    longitude < -180 ||
                    longitude > 180) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter a location name and valid coordinates.',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  _LocationEdit(
                    locationName: locationController.text.trim(),
                    latitude: latitude,
                    longitude: longitude,
                  ),
                );
              },
              child: const Text('Save correction'),
            ),
          ],
        ),
      );
      if (result == null || !context.mounted) return;
      await _runAction(
        context,
        ref,
        () => ref
            .read(adminServiceProvider)
            .updateMapReport(
              itemId: record.item.id,
              locationName: result.locationName,
              latitude: result.latitude,
              longitude: result.longitude,
            ),
        'edit location',
      );
    } finally {
      locationController.dispose();
      latitudeController.dispose();
      longitudeController.dispose();
    }
  }

  Future<void> _confirmAndRun(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String message,
    required Future<void> Function() action,
    required String actionLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _runAction(context, ref, action, actionLabel.toLowerCase());
    }
  }

  Future<void> _runAction(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
    String actionLabel,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not $actionLabel map report: $error')),
      );
    }
  }
}

class _ItemImagePreview extends StatelessWidget {
  const _ItemImagePreview({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 150,
        child: url == null
            ? const ColoredBox(
                color: Color(0xFFE9E4FB),
                child: Center(child: Icon(Icons.image_outlined, size: 36)),
              )
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0xFFE9E4FB),
                  child: Center(child: Icon(Icons.broken_image_outlined)),
                ),
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : const ColoredBox(
                        color: Color(0xFFE9E4FB),
                        child: Center(child: CircularProgressIndicator()),
                      ),
              ),
      ),
    );
  }
}

class _LocationEdit {
  const _LocationEdit({
    required this.locationName,
    required this.latitude,
    required this.longitude,
  });

  final String locationName;
  final double latitude;
  final double longitude;
}
