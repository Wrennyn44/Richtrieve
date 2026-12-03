import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/feed/data/models/item_model.dart';
import 'package:my_app/features/map/data/map_location.dart';
import 'package:my_app/features/map/data/repositories/location_repository.dart';
import 'package:my_app/features/map/presentation/state/map_provider.dart';
import 'package:my_app/features/map/presentation/utils/map_document.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('campus map starts at the configured Richwell coordinates', () {
    expect(CampusLocation.latitude, 14.9066389);
    expect(CampusLocation.longitude, 120.8945528);
    expect(CampusLocation.pinLatitude, 14.90602);
    expect(CampusLocation.pinLongitude, 120.89548);
    expect(CampusLocation.elevationMeters, 11);
    expect(CampusLocation.initialZoom, 18.5);
  });

  test(
    'Leaflet document contains real providers and the campus popup',
    () async {
      final document = await buildLeafletDocument(const []);

      expect(document, contains('leaflet@1.9.4'));
      expect(document, contains('ArcGIS/rest/services/World_Imagery'));
      expect(document, contains('tile.openstreetmap.org'));
      expect(document, contains('data-layer="campus"'));
      expect(document, contains('data-layer="hybrid"'));
      expect(document, contains('data:image/jpeg;base64,'));
      expect(document, isNot(contains('__CAMPUS_IMAGE_DATA__')));
      expect(document, contains('L.imageOverlay('));
      expect(
        document,
        contains(
          "map.on('click', (event) => showSelectedCoordinates(event.latlng))",
        ),
      );
      expect(document, contains("selectedCoordinateMarker.on('dragend'"));
      expect(document, contains('14.9066389° N, 120.8945528° E'));
      expect(document, contains('const CAMPUS = [14.90602, 120.89548]'));
      expect(document, contains('WV4W+F56'));
      expect(document, contains('Elevation: 11 meters'));
      expect(document, contains('id="tilt"'));
      expect(document, contains('title="Switch to 3D view"'));
      expect(document, contains("map.setPitch(is3D ? 55 : 0"));
      expect(document, contains('title="Rotate map in 3D"'));
      expect(document, contains('(map.getBearing() + 45) % 360'));
      expect(document, isNot(contains('ol.js')));
      expect(document, isNot(contains('campus.jpg')));
      expect(document, isNot(contains('__REPORTS_JSON__')));
    },
  );

  test(
    'report text is escaped before it is embedded in the Leaflet script',
    () async {
      final report = ItemModel(
        id: 'report-1',
        title: '</script><img src=x>',
        description: 'Report details',
        category: 'Other',
        type: ItemType.lost,
        locationName: 'Campus',
        latitude: 14.9,
        longitude: 120.8,
        reportedAt: DateTime.utc(2026),
        userId: 'user-1',
      );

      final document = await buildLeafletDocument([report]);

      expect(document, contains(r'\u003C/script\u003E\u003Cimg src=x\u003E'));
      expect(document, isNot(contains('</script><img src=x>')));
    },
  );

  test('location is requested only after the user asks for it', () async {
    final repository = _TestLocationRepository();
    final container = ProviderContainer(
      overrides: [locationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    expect(repository.requestCount, 0);
    await container.read(mapProvider.notifier).loadUserLocation();

    expect(repository.requestCount, 1);
    expect(container.read(mapProvider).userLocation?.latitude, 14.91);
  });
}

class _TestLocationRepository implements LocationRepository {
  int requestCount = 0;

  @override
  Future<LocationCoordinates> getCurrentPosition() async {
    requestCount++;
    return const LocationCoordinates(latitude: 14.91, longitude: 120.89);
  }

  @override
  Future<String> getAddressFromCoordinates(double lat, double lng) async =>
      'Richwell Colleges, Inc.';
}
