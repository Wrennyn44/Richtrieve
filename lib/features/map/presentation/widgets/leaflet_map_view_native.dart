import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _controllerReady = false;
  String? _errorMessage;
  String? _loadedItems;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    _initializeMap();
  }

  @override
  void didUpdateWidget(covariant LeafletMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controllerReady &&
        encodeMapReports(oldWidget.items) != encodeMapReports(widget.items)) {
      _loadMapDocument();
    }

    final oldLocation = oldWidget.currentLocation;
    final newLocation = widget.currentLocation;
    if (newLocation != null &&
        (oldLocation?.latitude != newLocation.latitude ||
            oldLocation?.longitude != newLocation.longitude)) {
      _controller.runJavaScript(
        'window.showCurrentLocation(${newLocation.latitude}, '
        '${newLocation.longitude});',
      );
    }

    final oldPin = oldWidget.selectedPin;
    final newPin = widget.selectedPin;
    if (_controllerReady &&
        newPin != null &&
        (oldPin?.latitude != newPin.latitude ||
            oldPin?.longitude != newPin.longitude)) {
      _controller.runJavaScript(
        'window.showSelectedPin(${newPin.latitude}, ${newPin.longitude});',
      );
    }
  }

  Future<void> _initializeMap() async {
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setBackgroundColor(const Color(0xFF0F172A));
      await _controller.addJavaScriptChannel(
        'FlutterChannel',
        onMessageReceived: _handleJavaScriptMessage,
      );

      _controllerReady = true;
      await _loadMapDocument();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not open the campus map: $error';
      });
    }
  }

  Future<void> _loadMapDocument({bool force = false}) async {
    try {
      final itemsJson = encodeMapReports(widget.items);
      if (!force && _loadedItems == itemsJson && !_isLoading) return;

      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      await _controller.loadHtmlString(
        await buildLeafletDocument(
          widget.items,
          pinSelectionEnabled: widget.pinSelectionEnabled,
          selectedPin: widget.selectedPin,
        ),
      );
      _loadedItems = itemsJson;
      if (mounted) {
        setState(() => _isLoading = false);
      }
      final location = widget.currentLocation;
      if (location != null) {
        await _controller.runJavaScript(
          'window.showCurrentLocation(${location.latitude}, '
          '${location.longitude});',
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not load the campus map: $error';
      });
    }
  }

  void _handleJavaScriptMessage(JavaScriptMessage message) {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      switch (data['event']) {
        case 'current_location_requested':
          widget.onCurrentLocationRequested();
          break;
        case 'map_error':
          if (mounted) {
            setState(() {
              _errorMessage =
                  data['message'] as String? ??
                  'Map tiles could not be loaded.';
            });
          }
          break;
        case 'map_recovered':
          if (mounted) setState(() => _errorMessage = null);
          break;
        case 'fullscreen_changed':
          final isFullscreen = data['isFullscreen'] as bool?;
          if (isFullscreen != null) widget.onFullscreenChanged(isFullscreen);
          break;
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
      }
    } on FormatException catch (error) {
      debugPrint('Invalid Leaflet map message: $error');
    } on TypeError catch (error) {
      debugPrint('Unexpected Leaflet map message: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        WebViewWidget(controller: _controller),
        if (_isLoading)
          const ColoredBox(
            color: Color(0xFF0F172A),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Color(0xFF8B5CF6)),
                  SizedBox(height: 14),
                  Text(
                    'Loading campus map…',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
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
                      onPressed: () => _loadMapDocument(force: true),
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
