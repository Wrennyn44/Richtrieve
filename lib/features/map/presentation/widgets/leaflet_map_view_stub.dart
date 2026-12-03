import 'package:flutter/material.dart';

import '../../data/repositories/location_repository.dart';
import '../../../feed/data/models/item_model.dart';

class LeafletMapView extends StatelessWidget {
  const LeafletMapView({
    required this.items,
    required this.currentLocation,
    required this.onCurrentLocationRequested,
    required this.onFullscreenChanged,
    required this.onItemSelected,
    super.key,
  });

  final List<ItemModel> items;
  final LocationCoordinates? currentLocation;
  final VoidCallback onCurrentLocationRequested;
  final ValueChanged<bool> onFullscreenChanged;
  final ValueChanged<String> onItemSelected;

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF0F172A),
      child: Center(
        child: Text(
          'The campus map is not supported on this platform.',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}
