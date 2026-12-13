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
    'Leaflet document has clean map canvas and collapsible controls sidebar',
    () async {
      final document = await buildLeafletDocument(const []);

      expect(document, contains('leaflet@1.9.4'));
      expect(document, contains('ArcGIS/rest/services/World_Imagery'));
      expect(document, contains('tile.openstreetmap.org'));
      expect(document, contains('data-layer="campus"'));
      expect(document, contains('data-layer="hybrid"'));
      expect(document, contains('id="sidebar-toggle"'));
      expect(document, contains('id="map-sidebar"'));
      expect(document, contains('data:image/jpeg;base64,'));
      expect(document, isNot(contains('__CAMPUS_IMAGE_DATA__')));
      expect(document, contains('L.imageOverlay('));
      expect(document, contains('const CAMPUS = [14.90602, 120.89548]'));
      expect(document, contains('id="tilt"'));
      expect(document, contains('title="Switch to 3D view"'));
      expect(document, contains("map.setPitch(is3D ? 55 : 0"));
      expect(document, contains('title="Rotate map in 3D"'));
      expect(document, contains('(map.getBearing() + 45) % 360'));
      // Removed overlays (#1 purple boundary/pin, #3 coordinate card, #4 compass, #5 location card)
      expect(document, isNot(contains('campus-boundary')));
      expect(document, isNot(contains('campus-pin')));
      expect(document, isNot(contains('id="coordinate-card"')));
      expect(document, isNot(contains('id="north-arrow"')));
      expect(document, isNot(contains('class="map-panel location-card"')));
      expect(document, isNot(contains('ol.js')));
      expect(document, isNot(contains('campus.jpg')));
      expect(document, isNot(contains('__REPORTS_JSON__')));
      expect(document, isNot(contains('__PIN_SELECTION_ENABLED__')));
      expect(document, isNot(contains('__SELECTED_PIN_JSON__')));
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
        approvalStatus: 'approved',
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

  test(
    'public map data excludes pending reports and includes marker details',
    () {
      final pending = ItemModel(
        id: 'pending-1',
        title: 'Private pending report',
        description: '',
        category: 'Other',
        type: ItemType.found,
        locationName: 'Campus',
        latitude: 14.9,
        longitude: 120.8,
        reportedAt: DateTime.utc(2026),
        userId: 'user-1',
      );
      final approved = ItemModel(
        id: 'approved-1',
        title: 'Approved report',
        description: 'Blue water bottle',
        category: 'Other',
        type: ItemType.found,
        imageUrl: 'https://example.com/item.jpg',
        locationName: 'Library',
        latitude: 14.91,
        longitude: 120.89,
        reportedAt: DateTime.utc(2026, 1, 2),
        userId: 'user-2',
        approvalStatus: 'approved',
      );

      final encoded = encodeMapReports([pending, approved]);

      expect(encoded, contains('Approved report'));
      expect(encoded, contains('https://example.com/item.jpg'));
      expect(encoded, contains('Blue water bottle'));
      expect(encoded, contains('2026-01-02'));
      expect(encoded, isNot(contains('Private pending report')));
    },
  );

  test('Leaflet map supports precise pin selection mode', () async {
    final document = await buildLeafletDocument(
      const [],
      pinSelectionEnabled: true,
      selectedPin: const LocationCoordinates(
        latitude: 14.91,
        longitude: 120.89,
      ),
    );

    expect(document, contains('const pinSelectionEnabled = true;'));
    expect(document, contains('const initialSelectedPin = [14.91,120.89];'));
    expect(document, contains("map.on('click'"));
    expect(document, contains("notifyFlutter('pin_selected'"));
  });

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
