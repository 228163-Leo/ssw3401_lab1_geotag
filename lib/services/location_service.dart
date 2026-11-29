import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Represents the outcome of checking and requesting location access.
enum LocationAccessState {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

class LocationPermissionResult {
  const LocationPermissionResult({
    required this.state,
    required this.message,
  });

  final LocationAccessState state;
  final String message;

  bool get isGranted => state == LocationAccessState.granted;
}

class LocationFetchResult {
  const LocationFetchResult({
    required this.accessState,
    required this.statusMessage,
    this.position,
    this.isLastKnownFallback = false,
  });

  final Position? position;
  final LocationAccessState accessState;
  final String statusMessage;
  final bool isLastKnownFallback;
}

/// Service wrapping Geolocator for permission handling, one-time GPS fetches,
/// live tracking streams, and offline-safe fallbacks (built on Week 6 tutorial).
class LocationService {
  /// Step 1: Verify GPS service is enabled and request runtime location permission.
  /// Handles denied and permanently denied states gracefully without throwing.
  Future<LocationPermissionResult> handleLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationPermissionResult(
        state: LocationAccessState.serviceDisabled,
        message:
            'Location services (GPS) are disabled. Enable GPS in device settings to tag coordinates.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return const LocationPermissionResult(
          state: LocationAccessState.denied,
          message:
              'Location permission was denied. Photos can still be captured, but GPS coordinates will not be tagged.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return const LocationPermissionResult(
        state: LocationAccessState.deniedForever,
        message:
            'Location permission is permanently denied. Open App Settings to grant location access.',
      );
    }

    return const LocationPermissionResult(
      state: LocationAccessState.granted,
      message: 'Location permission granted.',
    );
  }

  /// Step 2: Fetch one-time current GPS coordinates without freezing the UI.
  /// Uses a timeout and falls back to last known position when offline/indoors.
  Future<LocationFetchResult> getCurrentLocation() async {
    final permissionResult = await handleLocationPermission();
    if (!permissionResult.isGranted) {
      return LocationFetchResult(
        accessState: permissionResult.state,
        statusMessage: permissionResult.message,
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      return LocationFetchResult(
        position: position,
        accessState: LocationAccessState.granted,
        statusMessage: 'GPS coordinates acquired successfully.',
      );
    } on TimeoutException {
      // Offline / indoor fallback so the app remains smooth and responsive.
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return LocationFetchResult(
          position: lastKnown,
          accessState: LocationAccessState.granted,
          statusMessage:
              'GPS lock timed out (offline/indoor). Using last known GPS coordinates.',
          isLastKnownFallback: true,
        );
      }
      return const LocationFetchResult(
        accessState: LocationAccessState.granted,
        statusMessage:
            'GPS signal timed out and no last known position was available.',
      );
    } catch (e) {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return LocationFetchResult(
          position: lastKnown,
          accessState: LocationAccessState.granted,
          statusMessage: 'Using last known GPS coordinates.',
          isLastKnownFallback: true,
        );
      }
      return LocationFetchResult(
        accessState: LocationAccessState.granted,
        statusMessage: 'Unable to acquire GPS right now: $e',
      );
    }
  }

  /// Step 3: Live continuous GPS stream (matches Week 6 tutorial configuration).
  Stream<Position> getPositionStream() {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 2,
    );
    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
