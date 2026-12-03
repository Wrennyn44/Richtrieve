import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/location_repository.dart';

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return GeolocatorLocationRepository();
});

class MapState {
  final LocationCoordinates? userLocation;
  final bool isLoading;
  final String? locationError;

  const MapState({
    this.userLocation,
    this.isLoading = false,
    this.locationError,
  });
}

class MapNotifier extends StateNotifier<MapState> {
  final LocationRepository _repository;

  MapNotifier(this._repository) : super(const MapState());

  Future<void> loadUserLocation() async {
    state = MapState(userLocation: state.userLocation, isLoading: true);
    try {
      final position = await _repository.getCurrentPosition();
      state = MapState(userLocation: position);
    } catch (error) {
      state = MapState(
        userLocation: state.userLocation,
        locationError: error.toString().replaceFirst('Bad state: ', ''),
      );
      rethrow;
    }
  }
}

final mapProvider = StateNotifierProvider<MapNotifier, MapState>((ref) {
  return MapNotifier(ref.watch(locationRepositoryProvider));
});

final mapFullscreenProvider = StateProvider<bool>((ref) => false);
