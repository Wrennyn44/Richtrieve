import 'dart:convert';

import 'package:flutter/services.dart';

import '../../data/map_location.dart';
import '../../../feed/data/models/item_model.dart';

String encodeMapReports(List<ItemModel> items) {
  final json = jsonEncode(
    items
        .where(
          (item) =>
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

Future<String> buildLeafletDocument(List<ItemModel> items) async {
  final template = await rootBundle.loadString('assets/map/map.html');
  return template
      .replaceFirst('__REPORTS_JSON__', encodeMapReports(items))
      .replaceAll('__CAMPUS_NAME__', CampusLocation.name)
      .replaceAll('__CAMPUS_PLUS_CODE__', CampusLocation.plusCode)
      .replaceAll('__CAMPUS_ADDRESS__', CampusLocation.address)
      .replaceAll('__CAMPUS_LATITUDE__', CampusLocation.latitude.toString())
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
      .replaceAll('__INITIAL_ZOOM__', CampusLocation.initialZoom.toString());
}
