import 'dart:convert';

import 'package:flutter/services.dart';

import '../../data/map_location.dart';
import '../../data/repositories/location_repository.dart';
import '../../../feed/data/models/item_model.dart';

String encodeMapReports(List<ItemModel> items) {
  final json = jsonEncode(
    items
        .where(
          (item) =>
              item.approvalStatus == 'approved' &&
              item.latitude.isFinite &&
              item.longitude.isFinite &&
              item.latitude >= -90 &&
              item.latitude <= 90 &&
              item.longitude >= -180 &&
              item.longitude <= 180,
        )
        .map(
          (item) => {
            'id': item.id,
            'title': item.title,
            'description': item.description,
            'category': item.category,
            'type': item.type == ItemType.lost ? 'lost' : 'found',
            'location': item.locationName,
            'image': item.imageUrl,
            'date': item.reportedAt.toIso8601String(),
            'status': item.isResolved ? 'Resolved' : 'Open',
            'lat': item.latitude,
            'lon': item.longitude,
          },
        )
        .toList(),
  );
  return json
      .replaceAll('<', r'\u003C')
      .replaceAll('>', r'\u003E')
      .replaceAll('&', r'\u0026')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
}

Future<String>? _campusImageDataUrl;

Future<String> _loadCampusImageDataUrl() {
  return _campusImageDataUrl ??= rootBundle
      .load('assets/images/campus-map.jpg')
      .then(
        (image) =>
            'data:image/jpeg;base64,${base64Encode(image.buffer.asUint8List(image.offsetInBytes, image.lengthInBytes))}',
      );
}

Future<String> buildLeafletDocument(
  List<ItemModel> items, {
  bool pinSelectionEnabled = false,
  LocationCoordinates? selectedPin,
}) async {
  final template = await rootBundle.loadString('assets/map/map.html');
  final campusImageDataUrl = await _loadCampusImageDataUrl();
  return template
      .replaceFirst('__REPORTS_JSON__', encodeMapReports(items))
      .replaceFirst(
        '__PIN_SELECTION_ENABLED__',
        jsonEncode(pinSelectionEnabled),
      )
      .replaceFirst(
        '__SELECTED_PIN_JSON__',
        jsonEncode(
          selectedPin == null
              ? null
              : [selectedPin.latitude, selectedPin.longitude],
        ),
      )
      .replaceAll('__CAMPUS_IMAGE_DATA__', campusImageDataUrl)
      .replaceAll('__CAMPUS_NAME__', CampusLocation.name)
      .replaceAll('__CAMPUS_PLUS_CODE__', CampusLocation.plusCode)
      .replaceAll('__CAMPUS_ADDRESS__', CampusLocation.address)
      .replaceAll('__CAMPUS_LATITUDE__', CampusLocation.latitude.toString())
      .replaceAll(
        '__CAMPUS_DISPLAY_LATITUDE__',
        CampusLocation.latitude.toStringAsFixed(6),
      )
      .replaceAll('__CAMPUS_LONGITUDE__', CampusLocation.longitude.toString())
      .replaceAll(
        '__CAMPUS_PIN_LATITUDE__',
        CampusLocation.pinLatitude.toString(),
      )
      .replaceAll(
        '__CAMPUS_PIN_LONGITUDE__',
        CampusLocation.pinLongitude.toString(),
      )
      .replaceAll(
        '__CAMPUS_ELEVATION__',
        CampusLocation.elevationMeters.toString(),
      )
      .replaceAll(
        '__CAMPUS_IMAGE_NORTH__',
        CampusLocation.campusImageNorth.toString(),
      )
      .replaceAll(
        '__CAMPUS_IMAGE_SOUTH__',
        CampusLocation.campusImageSouth.toString(),
      )
      .replaceAll(
        '__CAMPUS_IMAGE_WEST__',
        CampusLocation.campusImageWest.toString(),
      )
      .replaceAll(
        '__CAMPUS_IMAGE_EAST__',
        CampusLocation.campusImageEast.toString(),
      )
      .replaceAll('__INITIAL_ZOOM__', CampusLocation.initialZoom.toString());
}
