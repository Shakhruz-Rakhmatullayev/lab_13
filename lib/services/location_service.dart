import 'package:geolocator/geolocator.dart';

import '../models/diary_entry.dart';

/// Why a GPS fix could not be taken. The UI reacts differently to each.
enum LocationProblem {
  /// Device GPS is switched off → offer `Geolocator.openLocationSettings()`.
  serviceDisabled,

  /// User tapped "Don't allow" this time → we may ask again next tap.
  denied,

  /// "Don't ask again" (Android) or denied once on iOS → the system will not
  /// show the dialog any more; only the app's Settings page can fix it.
  deniedForever,

  /// Timeout or platform error.
  failed,
}

class LocationException implements Exception {
  const LocationException(this.problem, this.message);

  final LocationProblem problem;
  final String message;

  @override
  String toString() => message;
}

/// Wraps the static `Geolocator` API so screens (and tests) depend on an
/// object that can be replaced with a fake.
class LocationService {
  const LocationService();

  /// Full runtime guard, in order:
  /// 1. GPS hardware enabled?  2. permission granted (ask if not)?
  /// 3. read the position with high accuracy.
  Future<GeoFix> getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(
        LocationProblem.serviceDisabled,
        'Location services are turned off. Please enable GPS.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
        LocationProblem.denied,
        'Location permission was denied.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        LocationProblem.deniedForever,
        'Location is blocked. Allow it in the app settings.',
      );
    }

    try {
      // Same as `desiredAccuracy: LocationAccuracy.high`; that parameter is
      // deprecated in geolocator 14 in favour of LocationSettings.
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return GeoFix(
        latitude: p.latitude,
        longitude: p.longitude,
        altitude: p.altitude,
        accuracy: p.accuracy,
        timestamp: p.timestamp,
      );
    } on Exception catch (e) {
      throw LocationException(
        LocationProblem.failed,
        'Could not get a GPS fix: $e',
      );
    }
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
