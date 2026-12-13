import 'package:flutter/material.dart';

import '../../data/repositories/location_repository.dart';
import '../../../feed/data/models/item_model.dart';

import 'leaflet_map_view_stub.dart'
    if (dart.library.io) 'leaflet_map_view_native.dart'
    if (dart.library.js_interop) 'leaflet_map_view_web.dart'
    as map_platform;

class LeafletMapView extends StatelessWidget {
  const LeafletMapView({
    required this.items,
    required this.currentLocation,
    required this.onCurrentLocationRequested,
    required this.onFullscreenChanged,
    required this.onItemSelected,
    this.pinSelectionEnabled = false,
    this.selectedPin,
    this.onPinSelected,
    super.key,
  }) : assert(!pinSelectionEnabled || onPinSelected != null);

  final List<ItemModel> items;
  final LocationCoordinates? currentLocation;
  final VoidCallback onCurrentLocationRequested;
  final ValueChanged<bool> onFullscreenChanged;
  final ValueChanged<String> onItemSelected;
  final bool pinSelectionEnabled;
  final LocationCoordinates? selectedPin;
  final ValueChanged<LocationCoordinates>? onPinSelected;

  @override
  Widget build(BuildContext context) {
    return map_platform.LeafletMapView(
      items: items,
      currentLocation: currentLocation,
      onCurrentLocationRequested: onCurrentLocationRequested,
      onFullscreenChanged: onFullscreenChanged,
      onItemSelected: onItemSelected,
      pinSelectionEnabled: pinSelectionEnabled,
      selectedPin: selectedPin,
      onPinSelected: onPinSelected,
    );
  }
}
