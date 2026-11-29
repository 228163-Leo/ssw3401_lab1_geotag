import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/geo_photo_record.dart';
import '../services/local_cache_service.dart';
import '../services/location_service.dart';

/// ViewModel (MVVM layer per Chapter 4) managing GPS state, live tracking,
/// photo capture + geotagging orchestration, and SharedPreferences caching.
class GeoCaptureViewModel extends ChangeNotifier {
  GeoCaptureViewModel({
    LocalCacheService? cacheService,
    LocationService? locationService,
  })  : _cacheService = cacheService ?? LocalCacheService(),
        _locationService = locationService ?? LocationService();

  final LocalCacheService _cacheService;
  final LocationService _locationService;

  GeoPhotoRecord? _cachedRecord;
  Position? _livePosition;
  StreamSubscription<Position>? _positionStreamSubscription;

  LocationAccessState? _locationAccessState;
  String _locationStatusMessage =
      'Tap Capture to tag a photo with GPS, or request location below.';
  bool _isLoadingCache = true;
  bool _isLoadingLocation = false;
  bool _isCapturing = false;
  bool _restoredFromCacheOnStartup = false;

  GeoPhotoRecord? get cachedRecord => _cachedRecord;
  Position? get livePosition => _livePosition;
  LocationAccessState? get locationAccessState => _locationAccessState;
  String get locationStatusMessage => _locationStatusMessage;
  bool get isLoadingCache => _isLoadingCache;
  bool get isLoadingLocation => _isLoadingLocation;
  bool get isCapturing => _isCapturing;
  bool get isLiveTracking => _positionStreamSubscription != null;
  bool get restoredFromCacheOnStartup => _restoredFromCacheOnStartup;

  bool get needsLocationRecovery =>
      _locationAccessState == LocationAccessState.denied ||
      _locationAccessState == LocationAccessState.deniedForever ||
      _locationAccessState == LocationAccessState.serviceDisabled;

  /// Automatically restores the last saved photo & GPS coordinates from
  /// SharedPreferences on startup without requiring manual refresh.
  Future<void> initialize() async {
    _isLoadingCache = true;
    notifyListeners();

    try {
      final loaded = await _cacheService.loadRecord();
      _cachedRecord = loaded;
      _restoredFromCacheOnStartup = loaded != null;
    } catch (e) {
      debugPrint('Failed to load cached record: $e');
    } finally {
      _isLoadingCache = false;
      notifyListeners();
    }
  }

  /// Requests location permission and fetches one-time GPS coordinates.
  Future<LocationFetchResult> fetchCurrentLocation() async {
    _isLoadingLocation = true;
    _locationStatusMessage = 'Requesting permission & fetching GPS position...';
    notifyListeners();

    final result = await _locationService.getCurrentLocation();
    _locationAccessState = result.accessState;
    _locationStatusMessage = result.statusMessage;
    if (result.position != null) {
      _livePosition = result.position;
    }

    _isLoadingLocation = false;
    notifyListeners();
    return result;
  }

  /// Starts continuous live GPS tracking (Week 6 tutorial feature).
  Future<void> startLiveTracking() async {
    if (_positionStreamSubscription != null) return;

    final permissionResult = await _locationService.handleLocationPermission();
    _locationAccessState = permissionResult.state;
    if (!permissionResult.isGranted) {
      _locationStatusMessage = permissionResult.message;
      notifyListeners();
      return;
    }

    _locationStatusMessage = 'Live GPS tracking active...';
    notifyListeners();

    _positionStreamSubscription =
        _locationService.getPositionStream().listen(
      (Position position) {
        _livePosition = position;
        final timeStr = DateTime.now().toIso8601String().substring(11, 19);
        _locationStatusMessage = 'Live GPS updated at $timeStr';
        notifyListeners();
      },
      onError: (Object error) {
        _locationStatusMessage = 'Live tracking error: $error';
        notifyListeners();
      },
    );
  }

  /// Stops live GPS stream cleanly to conserve battery (Chapter 3 & 5).
  void stopLiveTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    _locationStatusMessage = 'Live GPS tracking stopped.';
    notifyListeners();
  }

  /// Captures a photo using the provided camera callback, tags it with current
  /// GPS coordinates (handling denied permissions gracefully without crashing),
  /// and caches both the permanent image path and GPS data via SharedPreferences.
  Future<GeoPhotoRecord?> captureAndSavePhoto({
    required Future<XFile> Function() takePicture,
  }) async {
    if (_isCapturing) return null;

    _isCapturing = true;
    notifyListeners();

    try {
      // 1. Capture photo from camera hardware and persist to app storage
      final tempPhoto = await takePicture();
      final permanentPath = await _cacheService.persistPhotoFile(tempPhoto);

      // 2. Acquire GPS coordinates (never crashes if permission is denied)
      Position? taggedPosition;
      String statusLabel;

      if (isLiveTracking && _livePosition != null) {
        taggedPosition = _livePosition;
        statusLabel = 'GPS Tagged (Live Stream)';
      } else {
        final locationResult = await _locationService.getCurrentLocation();
        _locationAccessState = locationResult.accessState;
        _locationStatusMessage = locationResult.statusMessage;
        taggedPosition = locationResult.position;

        if (taggedPosition != null) {
          _livePosition = taggedPosition;
          statusLabel = locationResult.isLastKnownFallback
              ? 'Last Known GPS (Offline Fallback)'
              : 'GPS Tagged';
        } else {
          statusLabel = switch (locationResult.accessState) {
            LocationAccessState.denied => 'Location Permission Denied',
            LocationAccessState.deniedForever =>
              'Location Permanently Denied',
            LocationAccessState.serviceDisabled => 'GPS Service Disabled',
            LocationAccessState.granted => 'GPS Signal Unavailable',
          };
        }
      }

      // 3. Persist locally via SharedPreferences before cloud sync
      final record = GeoPhotoRecord(
        imagePath: permanentPath,
        latitude: taggedPosition?.latitude,
        longitude: taggedPosition?.longitude,
        accuracy: taggedPosition?.accuracy,
        altitude: taggedPosition?.altitude,
        capturedAt: DateTime.now(),
        locationStatus: statusLabel,
        isSyncedToCloud: false,
      );

      await _cacheService.saveRecord(record);
      _cachedRecord = record;
      _restoredFromCacheOnStartup = false;
      notifyListeners();
      return record;
    } finally {
      _isCapturing = false;
      notifyListeners();
    }
  }

  /// Clears cached photo metadata from SharedPreferences.
  Future<void> clearCache() async {
    await _cacheService.clearRecord();
    _cachedRecord = null;
    _restoredFromCacheOnStartup = false;
    notifyListeners();
  }

  Future<void> openLocationSettings() async {
    if (_locationAccessState == LocationAccessState.serviceDisabled) {
      await _locationService.openLocationSettings();
    } else {
      await _locationService.openAppSettings();
    }
  }

  @override
  void dispose() {
    // Always cancel stream subscriptions to prevent memory leaks & battery drain
    _positionStreamSubscription?.cancel();
    super.dispose();
  }
}
