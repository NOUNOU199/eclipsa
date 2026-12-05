import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/widgets.dart';
import '../../shared/repositories.dart';

typedef LiveMapPoint = ({double lat, double lon});

/// Full-screen map picker used by the live Explore and Plan screens.
class LiveMapPickerPage extends StatefulWidget {
  const LiveMapPickerPage({
    super.key,
    required this.initialLat,
    required this.initialLon,
    this.title = 'Choose a location',
  });

  final double initialLat;
  final double initialLon;
  final String title;

  static Future<LiveMapPoint?> show(
    BuildContext context, {
    required double initialLat,
    required double initialLon,
    String title = 'Choose a location',
  }) => Navigator.of(context).push<LiveMapPoint>(
    MaterialPageRoute<LiveMapPoint>(
      builder: (_) => LiveMapPickerPage(
        initialLat: initialLat,
        initialLon: initialLon,
        title: title,
      ),
    ),
  );

  @override
  State<LiveMapPickerPage> createState() => _LiveMapPickerPageState();
}

class _LiveMapPickerPageState extends State<LiveMapPickerPage> {
  final _controller = MapController();
  late LiveMapPoint _selected = (
    lat: widget.initialLat,
    lon: widget.initialLon,
  );
  bool _locating = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  LatLng get _point => LatLng(_selected.lat, _selected.lon);

  void _select(LatLng point) {
    setState(() => _selected = (lat: point.latitude, lon: point.longitude));
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const FeatureException(
          'Location services are disabled. Enable them or tap the map.',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const FeatureException(
          'Location permission was denied. Tap the map to select a point.',
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      final next = (lat: position.latitude, lon: position.longitude);
      setState(() => _selected = next);
      _controller.move(LatLng(next.lat, next.lon), 13);
    } catch (error) {
      if (mounted) {
        showMessage(
          context,
          error is FeatureException
              ? error.message
              : 'Could not read location.',
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: const Text('Use location'),
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: _point,
                initialZoom: 10,
                minZoom: 2,
                maxZoom: 19,
                onTap: (_, point) => _select(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'app.astrogaze.astrogaze',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _point,
                      width: 46,
                      height: 46,
                      child: const Icon(
                        Icons.location_pin,
                        size: 42,
                        color: Color(0xffe1a57f),
                      ),
                    ),
                  ],
                ),
                const Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 10, color: Colors.black87),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${_selected.lat.toStringAsFixed(5)}, '
                      '${_selected.lon.toStringAsFixed(5)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    const Text('Tap anywhere on the map to move the pin.'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _locating ? null : _useCurrentLocation,
                            icon: const Icon(Icons.my_location),
                            label: Text(
                              _locating ? 'Locating…' : 'Use my location',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () =>
                                Navigator.of(context).pop(_selected),
                            child: const Text('Use this point'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
