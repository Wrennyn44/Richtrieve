import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../feed/presentation/state/feed_provider.dart';
import '../state/map_provider.dart';
import '../widgets/leaflet_map_view.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  Future<void> _requestCurrentLocation() async {
    try {
      await ref.read(mapProvider.notifier).loadUserLocation();
    } catch (_) {
      if (!mounted) return;
      final message = ref.read(mapProvider).locationError;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message ?? 'Could not get your current location.'),
            backgroundColor: AppColors.lost,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(mapProvider);
    final itemsAsync = ref.watch(allItemsStreamProvider);
    final approvedItems = itemsAsync.valueOrNull
        ?.where((item) => item.approvalStatus == 'approved')
        .toList();

    return Scaffold(
      backgroundColor: AppColors.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          LeafletMapView(
            items: approvedItems ?? const [],
            currentLocation: mapState.userLocation,
            onCurrentLocationRequested: _requestCurrentLocation,
            onFullscreenChanged: (isFullscreen) {
              ref.read(mapFullscreenProvider.notifier).state = isFullscreen;
            },
            onItemSelected: (itemId) {
              ref.read(mapFullscreenProvider.notifier).state = false;
              context.push('/items/$itemId');
            },
          ),
          if (mapState.isLoading)
            const Positioned(
              top: 16,
              left: 16,
              child: _MapStatusChip(
                icon: Icons.my_location,
                label: 'Finding your location…',
              ),
            ),
          if (itemsAsync.hasError)
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: _MapStatusChip(
                icon: Icons.info_outline,
                label: 'Could not load item reports. The campus map is still available.',
                onRetry: () => ref.invalidate(allItemsStreamProvider),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapStatusChip extends StatelessWidget {
  const _MapStatusChip({required this.icon, required this.label, this.onRetry});

  final IconData icon;
  final String label;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.deepNavy.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.lavenderGlow),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            if (onRetry != null)
              IconButton(
                onPressed: onRetry,
                tooltip: 'Retry',
                icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}
