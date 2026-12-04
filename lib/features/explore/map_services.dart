import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../shared/models.dart';
import '../../shared/repositories.dart';

class MapLayer {
  const MapLayer({
    required this.name,
    required this.url,
    required this.attribution,
    this.attributionUrl,
  });
  final String name;
  final String url;
  final String attribution;
  final String? attributionUrl;
}

abstract interface class MapProvider {
  MapLayer get base;
  List<MapLayer> get overlays;
}

class OpenStreetMapProvider implements MapProvider {
  const OpenStreetMapProvider();
  @override
  MapLayer get base => const MapLayer(
    name: 'Street map',
    url: String.fromEnvironment(
      'ASTROGAZE_MAP_TILES_URL',
      defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    ),
    attribution: String.fromEnvironment(
      'ASTROGAZE_MAP_ATTRIBUTION',
      defaultValue: '© OpenStreetMap contributors',
    ),
    attributionUrl: String.fromEnvironment(
      'ASTROGAZE_MAP_ATTRIBUTION_URL',
      defaultValue: 'https://www.openstreetmap.org/copyright',
    ),
  );
  @override
  List<MapLayer> get overlays => const [];
}

final mapProvider = Provider<MapProvider>(
  (ref) => const OpenStreetMapProvider(),
);
final selectedPointProvider = NotifierProvider<SelectedPoint, Coordinates?>(
  SelectedPoint.new,
);

class SelectedPoint extends Notifier<Coordinates?> {
  @override
  Coordinates? build() => null;
  void select(Coordinates value) => state = value;
}

abstract interface class DeviceLocation {
  Future<Coordinates> locate();
  Future<LocationPermission> permission();
  Future<bool> openSettings();
}

class GeolocatorDeviceLocation implements DeviceLocation {
  @override
  Future<LocationPermission> permission() => Geolocator.checkPermission();

  @override
  Future<bool> openSettings() => Geolocator.openAppSettings();

  @override
  Future<Coordinates> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const FeatureException(
        'Turn on your device’s location services to use GPS.',
      );
    }
    var status = await permission();
    if (status == LocationPermission.denied) {
      status = await Geolocator.requestPermission();
    }
    if (status == LocationPermission.deniedForever) {
      throw const FeatureException(
        'Allow location access in your device’s app settings.',
      );
    }
    if (status == LocationPermission.denied ||
        status == LocationPermission.unableToDetermine) {
      throw const FeatureException(
        'Location permission was declined. You can still select any point on the map.',
      );
    }
    final point = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    return Coordinates(point.latitude, point.longitude);
  }
}

final deviceLocationProvider = Provider<DeviceLocation>(
  (ref) => GeolocatorDeviceLocation(),
);

String coordinateRoute(String path, Coordinates point, {DateTime? night}) =>
    Uri(
      path: path,
      queryParameters: {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        if (night != null) 'night': night.toIso8601String(),
      },
    ).toString();

Coordinates? coordinatesFromUri(Uri uri) {
  final lat = double.tryParse(uri.queryParameters['lat'] ?? '');
  final lon = double.tryParse(uri.queryParameters['lon'] ?? '');
  if (lat == null ||
      lon == null ||
      !lat.isFinite ||
      !lon.isFinite ||
      lat.abs() > 90 ||
      lon.abs() > 180) {
    return null;
  }
  return Coordinates(lat, lon);
}
