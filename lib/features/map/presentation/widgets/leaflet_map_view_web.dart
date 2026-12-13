import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../data/repositories/location_repository.dart';
import '../../../feed/data/models/item_model.dart';
import '../utils/map_document.dart';

class LeafletMapView extends StatefulWidget {
  const LeafletMapView({
    required this.items,
    required this.currentLocation,
    required this.onCurrentLocationRequested,
    required this.onFullscreenChanged,
    required this.onItemSelected,
    required this.pinSelectionEnabled,
    required this.selectedPin,
    required this.onPinSelected,
    super.key,
  });

  final List<ItemModel> items;
  final LocationCoordinates? currentLocation;
  final VoidCallback onCurrentLocationRequested;
  final ValueChanged<bool> onFullscreenChanged;
  final ValueChanged<String> onItemSelected;
  final bool pinSelectionEnabled;
  final LocationCoordinates? selectedPin;
  final ValueChanged<LocationCoordinates>? onPinSelected;

  @override
  State<LeafletMapView> createState() => _LeafletMapViewState();
}

class _LeafletMapViewState extends State<LeafletMapView> {
  static int _nextViewId = 0;

  late final String _viewType;
  late final web.HTMLIFrameElement _iframe;
  late final web.EventListener _messageListener;
  bool _isLoading = true;
  String? _errorMessage;
  String? _loadedItems;

  @override
  void initState() {
    super.initState();
    _viewType = 'richtrieve-leaflet-map-${_nextViewId++}';
    _iframe = web.HTMLIFrameElement()
      ..title = 'Interactive map of Richwell Colleges'
      ..allow = 'geolocation; fullscreen'
      ..allowFullscreen = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.border = '0';
    _messageListener = _handleParentMessage.toJS;
    web.window.addEventListener('message', _messageListener);
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _iframe,
    );
    _loadMapDocument();
  }

  @override
  void didUpdateWidget(covariant LeafletMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (encodeMapReports(oldWidget.items) != encodeMapReports(widget.items)) {
      _loadMapDocument();
    } else {
      final oldPin = oldWidget.selectedPin;
      final newPin = widget.selectedPin;
      if (newPin != null &&
          (oldPin?.latitude != newPin.latitude ||
              oldPin?.longitude != newPin.longitude)) {
        _iframe.contentWindow?.postMessage(
          {
            'source': 'richtrieve-campus-map',
            'event': 'set_selected_pin',
            'latitude': newPin.latitude,
            'longitude': newPin.longitude,
          }.jsify(),
          web.window.location.origin.toJS,
        );
      }
    }
  }

  Future<void> _loadMapDocument() async {
    try {
      final itemsJson = encodeMapReports(widget.items);
      if (_loadedItems == itemsJson && !_isLoading) return;
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      _iframe.srcdoc = (await buildLeafletDocument(
        widget.items,
        pinSelectionEnabled: widget.pinSelectionEnabled,
        selectedPin: widget.selectedPin,
      )).toJS;
      _loadedItems = itemsJson;
      if (mounted) setState(() => _isLoading = false);
    } on FlutterError catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not load the campus map: $error';
      });
    }
  }

  void _handleParentMessage(web.Event event) {
    final message = event as web.MessageEvent;
    if (message.origin != web.window.location.origin ||
        message.source != _iframe.contentWindow) {
      return;
    }

    final data = message.data.dartify();
    if (data is! Map<Object?, Object?> ||
        data['source'] != 'richtrieve-campus-map') {
      return;
    }

    switch (data['event']) {
      case 'item_clicked':
        final itemId = data['id']?.toString();
        if (itemId != null) widget.onItemSelected(itemId);
        break;
      case 'pin_selected':
        final latitude = data['latitude'];
        final longitude = data['longitude'];
        if (latitude is num && longitude is num) {
          widget.onPinSelected?.call(
            LocationCoordinates(
              latitude: latitude.toDouble(),
              longitude: longitude.toDouble(),
            ),
          );
        }
        break;
      case 'map_error':
        if (mounted) {
          setState(() {
            _errorMessage =
                data['message'] as String? ?? 'Map tiles could not be loaded.';
          });
        }
        break;
      case 'map_recovered':
        if (mounted) setState(() => _errorMessage = null);
        break;
      case 'fullscreen_changed':
        final isFullscreen = data['isFullscreen'];
        if (isFullscreen is bool) widget.onFullscreenChanged(isFullscreen);
        break;
    }
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _messageListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        HtmlElementView(viewType: _viewType),
        if (_isLoading)
          const ColoredBox(
            color: Color(0xFF0F172A),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF8B5CF6)),
            ),
          ),
        if (_errorMessage case final message?)
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Material(
              color: const Color(0xFF7F1D1D),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_outlined, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Retry map',
                      color: Colors.white,
                      onPressed: _loadMapDocument,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
